// SPDX-License-Identifier: MIT

pragma solidity 0.8.30;

import { Ownable } from "../lib/openzeppelin-contracts/contracts/access/Ownable.sol";
import { ERC20 } from "../lib/openzeppelin-contracts/contracts/token/ERC20/ERC20.sol";
import { IERC20 } from "../lib/openzeppelin-contracts/contracts/token/ERC20/IERC20.sol";
import { SafeERC20 } from "../lib/openzeppelin-contracts/contracts/token/ERC20/utils/SafeERC20.sol";
import { IAggregator } from "./interfaces/IAggregator.sol";

/**
 * @title Presale ERC-20 Contract.
 * @author peerezdev
 * @notice Presale contract for use in a launchpad for ERC-20 tokens.
 */
contract Presale is Ownable {
    using SafeERC20 for IERC20;

    address public tokenToSell;
    address public usdc;
    address public usdt;

    uint8 public constant FEETODEVELOPER = 5;
    address public constant DEVELOPER = 0x3081bDbE92c76B43D2154EA0C0AB20cBd6fc77D1;

    address public treasury;
    address public aggregatorAddress;

    uint256 public endTimeSale;

    bool public paused = false;

    struct Phase {
        uint256 price;
        uint256 maxTokens;
        uint256 soldTokens;
        uint256 minPurchase;
        uint256 maxPurchase;
        bool useWhitelist;
        uint256 startTime;
        uint256 endTime;
        bool deleted;
    }

    Phase[] public phases;
    uint256 public currentPhase;

    mapping(uint256 => mapping(address => uint256)) public userPurchasesByPhaseUsd;
    mapping(address => uint256) public userTotalTokensToClaim;
    mapping(uint256 => mapping(address => bool)) public whitelistPhases;
    mapping(address => uint8) public tokenDecimals;

    event TokensBought(address indexed user, uint256 tokenAmountToReceive, uint256 tokenAmountSpended);
    event TokensClaimed(address indexed user, uint256 tokenAmount);
    event PhaseCreated(uint256 id, uint256 price, uint256 startTime, uint256 endTime);
    event PhaseAdvanced(uint256 newPhase);

    error InsufficientAmount(uint256 provided, uint256 required);
    error MaxPurchaseExceeded( uint256 provided, uint256 available);
    error MaxTokensPerPhaseSurpassed(uint256 provided, uint256 available);
    error NoActivePhase();
    error NotExpectedPhase(uint256 expected, uint256 current);


    constructor(address _tokenToSell, address _usdc, address _usdt, address _aggregatorAddress, address _treasury) Ownable(msg.sender) {
        require(_tokenToSell != address(0), "Address(0) is invalid to _tokenToSell");
        require(_usdc != address(0), "Address(0) is invalid to _usdc");
        require(_usdt != address(0), "Address(0) is invalid to _usdt");
        require(_aggregatorAddress != address(0), "Address(0) is invalid to _aggregatorAddress");
        require(_treasury != address(0), "Address(0) is invalid to _treasury");
        tokenToSell = _tokenToSell;
        usdc = _usdc; // Base USDC => 0x833589fCD6eDb6E08f4c7C32D4f71b54bdA02913
        usdt = _usdt; // Base USDT => 0xfde4C96c8593536E31F229EA8f37b2ADa2699bb2
        aggregatorAddress = _aggregatorAddress; // Base Oracle Ether Price => 0x71041dddad3595F9CEd3DcCFBe3D1F4b0a16Bb70
        treasury = _treasury;
    }

    function addPaymentToken(address _token) private returns (uint8) {
        uint8 _decimals = ERC20(_token).decimals();
        tokenDecimals[_token] = _decimals;
        return _decimals;
        
    } 

    function normalizeTo18(address _tokenToNormalize, uint256 _amountToNormalize) internal returns (uint256) {
        uint8 _decimals = tokenDecimals[_tokenToNormalize];
        if (_decimals == 0) {
            _decimals = addPaymentToken(_tokenToNormalize);
        }

        if (_decimals == 18) {
        return _amountToNormalize;
        }

        if (_decimals < 18) {
            return _amountToNormalize * 10 ** (18 - _decimals);
        }

        // poco común, pero posible
        return _amountToNormalize / 10 ** (_decimals - 18);
    }

    /**
     * @notice Allows the owner to pause the contract.
     */
    function pause() public onlyOwner() {
        paused = true;
    }

    /**
     * @notice Allows the owner to unpause the contract.
     */
    function unpause() public onlyOwner() {
        paused = false;
    }

    modifier notPaused() {
        require(!paused, "The contract is paused");
        _;
    }

    /**
     * @notice Checks if the times are overlapping with other phases.
     * @dev When this function is used in addPhase(), _skipPhase will be an index not used in phases to avoid skipping any phase.
     * When used in modifyStartTime() and modifyEndTime(), _skipPhase must be the index of the phase being modified to avoid checking that phase.
     * @param _startTime The timestamp to check if it overlaps with other phases.
     * @param _endTime The timestamp to check if it overlaps with other phases.
     * @param _skipPhase Used to skip the check of a specific phase, only use when modifying a start or end time of a phase. 
     * @return True if it overlaps with any phase, false if not.
     */
    function checkOverlappingPhases(uint256 _startTime, uint256 _endTime, uint256 _skipPhase) internal view returns (bool) {
        for(uint256 _i = 0; _i < phases.length; _i++) {
            if (!phases[_i].deleted && _i != _skipPhase &&
                ((_startTime > phases[_i].startTime && _startTime < phases[_i].endTime) || 
                (_endTime > phases[_i].startTime && _endTime < phases[_i].endTime) || 
                (_startTime <= phases[_i].startTime && _endTime >= phases[_i].endTime))) {
                return true;
            }
        }
        return false;
    }

    /**
     * @notice Creates a phase of the presale to buy tokens with specific conditions.
     * @dev The price cannot be 0 because it is used as a divisor in other functions and could result in division by zero.
     * @param _price Price in USD that one token costs to the user.
     * @param _maxTokens Number of tokens that can be sold in that phase.
     * @param _minPurchase Minimum purchase in USD that the user can make.
     * @param _maxPurchase Maximum purchase in USD that the user can make.
     * @param _useWhitelist If the phase must use a whitelist to allow buying.
     * @param _startTime Initial timestamp that allows users to buy tokens.
     * @param _endTime End timestamp that allows users to buy tokens.
     */
    function addPhase(uint256 _price, uint256 _maxTokens, uint256 _minPurchase, uint256 _maxPurchase, bool _useWhitelist, uint256 _startTime, uint256 _endTime) public onlyOwner() {
        require(_price > 0, "The price cannot be less than 0");
        require(_maxTokens > 0, "The _maxTokens have to be more than 0");
        require(_minPurchase > 0, "The _minPurchase have to be more than 0");
        require(_maxPurchase > _minPurchase, "The _maxPurchase have to be more that _minPurchase");
        require(_startTime >= block.timestamp, "The _startTime have to be more that block.timestamp");
        require(_endTime > _startTime, "The _endTime have to be more that _startTime");

        bool _overlaps = checkOverlappingPhases(_startTime, _endTime, phases.length);
        require(!_overlaps, "This phase overlaps with other");
        
        phases.push();
        Phase storage _phase = phases[phases.length - 1];
        _phase.price = _price;
        _phase.maxTokens = _maxTokens;
        _phase.minPurchase = _minPurchase;
        _phase.maxPurchase = _maxPurchase;
        _phase.useWhitelist = _useWhitelist;
        _phase.startTime = _startTime;
        _phase.endTime = _endTime;
        _phase.deleted = false;

        if (phases.length == 1 || _endTime > endTimeSale) {
            endTimeSale = _endTime;
        }

        emit PhaseCreated(phases.length - 1, _price, _startTime,_endTime);
    }

    function getPhase(uint256 _id) public view returns (Phase memory) {
        require(_id < phases.length, "The phase does not exist");
        return phases[_id];
    }

    /**
     * @notice Modifies the startTime of a specific phase.
     * @param _id ID of the phase to modify startTime.
     * @param _startTime The timestamp used to start the phase.
     */
    function modifyStartTime(uint256 _id, uint256 _startTime) public onlyOwner() {
        require(_id < phases.length, "The phase does not exist");
        require(_startTime >= block.timestamp, "The _startTime have to be more that block.timestamp");
        require(_startTime < phases[_id].endTime, "The _startTime have to be less that endTime");

        bool _overlaps = checkOverlappingPhases(_startTime, phases[_id].endTime, _id);
        require(!_overlaps, "This phase overlaps with other");
        phases[_id].startTime = _startTime;
    }
    /**
     * @notice Modifies the endTime of a specific phase.
     * @dev If the _endTime is greater than endTimeSale or the endTime of the phase being modified has the 
     * same value as endTimeSale, assigns the _endTime to endTimeSale.
     * @param _id ID of the phase to modify endTime.
     * @param _endTime The timestamp used to end the phase.
     */
    function modifyEndTime(uint256 _id, uint256 _endTime) public onlyOwner() {
        require(_id < phases.length, "The phase does not exist");
        require(_endTime > phases[_id].startTime, "The _endTime have to be more that startTime");

        bool _overlaps = checkOverlappingPhases(phases[_id].startTime, _endTime, _id);
        require(!_overlaps, "This phase overlaps with other");

        if (_endTime > endTimeSale || endTimeSale == phases[_id].endTime) {
            endTimeSale = _endTime;
        }

        phases[_id].endTime = _endTime;
    }

    function deletePhase(uint256 _id) public onlyOwner() {
        require(_id < phases.length, "The phase does not exist");
        require(!phases[_id].deleted, "The phase is already deleted");

        phases[_id].deleted = true;
        _recalculateSaleTimes();
    }

    function _recalculateSaleTimes() private {
        if (phases.length == 0) return;

        uint256 maxEndTime = 0;
        for (uint256 _i = 0; _i < phases.length; _i++) {
            if (!phases[_i].deleted) {
                if (phases[_i].endTime > maxEndTime) {
                    maxEndTime = phases[_i].endTime;
                }
            }
        }
        endTimeSale = maxEndTime;
    }


    function getCurrentPhase() public view returns (uint256) {
        for (uint256 _i = 0; _i < phases.length; _i++) {
            if (block.timestamp >= phases[_i].startTime && block.timestamp <= phases[_i].endTime && !phases[_i].deleted) {
                return _i;
            }
        } 
        revert NoActivePhase();
    }

    function _updatePhase() private {
        uint256 _activePhase = getCurrentPhase();
        if (_activePhase != currentPhase) {
            currentPhase = _activePhase;
            emit PhaseAdvanced(currentPhase);
        }
    }

    function getEtherPrice() internal view returns (uint256) {
        uint256 _price = IAggregator(aggregatorAddress).latestRound();
        uint8 _decimals = IAggregator(aggregatorAddress).decimals();
        _price = _price * (10 ** (18 - _decimals));
        require(_price > 0, "Invalid price");
        return _price;
    }

    function changeTreasury(address _newTreasury) external onlyOwner() {
        require(_newTreasury != address(0), "Invalid address");
        treasury = _newTreasury;
    }

    // function getUserWhitelisted(uint256 _id, address _user) public view returns (bool) {
    //     require(_id < phases.length, "The phase does not exist");
    //     require(phases[_id].useWhitelist, "This phase does not use whitelist");
    //     return whitelistPhases[_id][_user];
    // }

    function addToWhitelist(uint256 _id, address _user) public onlyOwner() {
        require(_id < phases.length, "The phase does not exist");
        require(phases[_id].useWhitelist, "This phase does not use whitelist");
        whitelistPhases[_id][_user] = true;
    }

    function removeFromWhitelist(uint256 _id, address _user) public onlyOwner() {
        require(_id < phases.length, "The phase does not exist");
        require(phases[_id].useWhitelist, "This phase does not use whitelist");
        whitelistPhases[_id][_user] = false;
    }

    function buyTokensWithStable(address _tokenPayment, uint256 _tokenPaymentAmount, uint256 _expectedPhase) external notPaused() {
        require(phases.length > 0, "No phases to buy");
        _updatePhase();
        if (currentPhase != _expectedPhase) {
            revert NotExpectedPhase(_expectedPhase, currentPhase);
        }
        
        require(_tokenPayment == usdc || _tokenPayment == usdt, "Invalid token payment");
        require(IERC20(_tokenPayment).allowance(msg.sender, address(this)) >= _tokenPaymentAmount, "Not enough allowance");
        require(IERC20(_tokenPayment).balanceOf(msg.sender) >= _tokenPaymentAmount, "Not enough balance");

        Phase memory _phase = phases[currentPhase];
        uint256 _userPurchaseCurrentPhase = userPurchasesByPhaseUsd[currentPhase][msg.sender];

        uint256 _tokenPaymentAmount18 = normalizeTo18(_tokenPayment, _tokenPaymentAmount);

        if (_phase.useWhitelist) {
            require(whitelistPhases[currentPhase][msg.sender], "Not whitelisted");
        }
        if (_tokenPaymentAmount18 < _phase.minPurchase) {
            revert InsufficientAmount( _tokenPaymentAmount18, _phase.minPurchase);
        }
        if (_tokenPaymentAmount18 + _userPurchaseCurrentPhase > _phase.maxPurchase) {
            revert MaxPurchaseExceeded(_tokenPaymentAmount18, _phase.maxPurchase - _userPurchaseCurrentPhase);
        }

        uint256 _tokenAmountToReceive = _tokenPaymentAmount18 * 1e18 / _phase.price;

        if (_phase.soldTokens + _tokenAmountToReceive > _phase.maxTokens) {
            revert MaxTokensPerPhaseSurpassed(_tokenAmountToReceive, _phase.maxTokens - _phase.soldTokens);
        }
        
        phases[currentPhase].soldTokens += _tokenAmountToReceive;
        userPurchasesByPhaseUsd[currentPhase][msg.sender] += _tokenPaymentAmount18;
        userTotalTokensToClaim[msg.sender] += _tokenAmountToReceive;

        uint256 _amountToDeveloper = _tokenPaymentAmount * FEETODEVELOPER / 1000;
        uint256 _amountToTreasury = _tokenPaymentAmount - _amountToDeveloper;

        IERC20(_tokenPayment).safeTransferFrom(msg.sender, DEVELOPER, _amountToDeveloper);
        IERC20(_tokenPayment).safeTransferFrom(msg.sender, treasury, _amountToTreasury);

        emit TokensBought(msg.sender, _tokenAmountToReceive, _tokenPaymentAmount);
    }

    function buyTokensWithEther(uint256 _expectedPhase) external payable notPaused() {
        require(phases.length > 0, "No phases to buy");
        _updatePhase();
        if (currentPhase != _expectedPhase) {
            revert NotExpectedPhase(_expectedPhase, currentPhase);
        }

        Phase memory _phase = phases[currentPhase];
        uint256 _userPurchaseCurrentPhase = userPurchasesByPhaseUsd[currentPhase][msg.sender];

        uint256 _etherPrice = getEtherPrice();
        uint256 _amount = msg.value * _etherPrice / 1e18;

        if (_phase.useWhitelist) {
            require(whitelistPhases[currentPhase][msg.sender], "Not whitelisted");
        }
        if (_amount < _phase.minPurchase) {
            revert InsufficientAmount( _amount, _phase.minPurchase);
        }
        if (_amount + _userPurchaseCurrentPhase > _phase.maxPurchase) {
            revert MaxPurchaseExceeded(_amount, _phase.maxPurchase - _userPurchaseCurrentPhase);
        }

        uint256 _tokenAmountToReceive = _amount * 1e6 / _phase.price;

        if (_phase.soldTokens + _tokenAmountToReceive > _phase.maxTokens) {
            revert MaxTokensPerPhaseSurpassed(_tokenAmountToReceive, _phase.maxTokens - _phase.soldTokens);
        }

        phases[currentPhase].soldTokens += _tokenAmountToReceive;
        userPurchasesByPhaseUsd[currentPhase][msg.sender] += _amount;
        userTotalTokensToClaim[msg.sender] += _tokenAmountToReceive;

        uint256 _amountToDeveloper = msg.value * FEETODEVELOPER / 1000;
        uint256 _amountToTreasury = msg.value - _amountToDeveloper;

        (bool _successToDeveloper, ) = DEVELOPER.call{value: _amountToDeveloper}("");
        require(_successToDeveloper, "Transfer to developer failed");

        (bool _successToTreasury, ) = treasury.call{value: _amountToTreasury}("");
        require(_successToTreasury, "Transfer to treasury failed");

        emit TokensBought(msg.sender, _tokenAmountToReceive, _amount);
    }

    function claim() external notPaused() {
        require(endTimeSale > 0, "The sale has not started yet");
        require(block.timestamp > endTimeSale, "The sale has not ended");
        uint256 _amountToClaim = userTotalTokensToClaim[msg.sender];
        require(_amountToClaim > 0, "Nothing to claim");
        require(IERC20(tokenToSell).balanceOf(address(this)) >= _amountToClaim, "Not enough tokens to claim in the contract");

        userTotalTokensToClaim[msg.sender] = 0;

        IERC20(tokenToSell).safeTransfer(msg.sender, _amountToClaim);
        
        emit TokensClaimed(msg.sender, _amountToClaim);
    }

    function withdrawEmergency(uint256 _amount) public onlyOwner() {
        require(IERC20(tokenToSell).balanceOf(address(this)) >= _amount, "Not enough tokens to withdraw in the contract");

        IERC20(tokenToSell).safeTransfer(msg.sender, _amount);
    }


}