// SPDX-License-Identifier: MIT

pragma solidity 0.8.30;

import {Test} from "../lib/forge-std/src/Test.sol";
import {console} from "../lib/forge-std/src/console.sol";
import {Presale} from "../src/Presale.sol";
import {ERC20} from "../lib/openzeppelin-contracts/contracts/token/ERC20/ERC20.sol";
import {IERC20} from "../lib/openzeppelin-contracts/contracts/token/ERC20/IERC20.sol";
import {IAggregator} from "../src/interfaces/IAggregator.sol";

contract MockTokenPresale is ERC20 {
    constructor() ERC20("MockTokenPS", "MTPS") {}

    function mint(address _user, uint256 _amount) external {
        _mint(_user, _amount);
    }
}

contract PresaleTest is Test {
    Presale presale;
    address tokenToSell;
    address usdc = 0x833589fCD6eDb6E08f4c7C32D4f71b54bdA02913;
    address usdt = 0xfde4C96c8593536E31F229EA8f37b2ADa2699bb2;
    address usds = 0x820C137fa70C8691f0e44Dc420a5e53c168921Dc;
    address aggregatorAddress = 0x71041dddad3595F9CEd3DcCFBe3D1F4b0a16Bb70;
    address treasury = 0x54961C412E5a189eF27f18655D3Bb4C06E4651FE;

    address deployer = 0xc66Ce5746E04B74aE89D0013d6bFdDf66Bdd11f0;

    uint256 amountTokenToFund = 6000000 * 1e18;
    uint256 blockToUse = 41031577;

    address randomUser = vm.addr(1);
    address randomUserWithUsdc = 0x69b07d290e63d353C6485936c6B67B9fFf452AC3;

    function setUp() external {
        vm.startPrank(deployer);
        MockTokenPresale mockToken = new MockTokenPresale();
        tokenToSell = address(mockToken);

        presale = new Presale(tokenToSell, usdc, usdt, aggregatorAddress, treasury);

        mockToken.mint(address(presale), amountTokenToFund);
        vm.stopPrank();
    }

    function testPauseNotOwner() external {
        vm.startPrank(randomUser);
        vm.expectRevert();
        presale.pause();
        vm.stopPrank();
    }

    function testPauseSuccess() external {
        vm.startPrank(deployer);

        bool _pausedBefore = presale.paused();
        assert(!_pausedBefore);
        presale.pause();
        bool _pausedAfter = presale.paused();
        assert(_pausedAfter);

        vm.stopPrank();
    }
    function testUnpauseNotOwner() external {
        vm.startPrank(randomUser);
        vm.expectRevert();
        presale.unpause();
        vm.stopPrank();
    }

    function testUnpauseSuccess() external {
        vm.startPrank(deployer);
        bool _pausedBefore = presale.paused();
        assert(!_pausedBefore);
        presale.pause();
        bool _pausedMiddle = presale.paused();
        assert(_pausedMiddle);
        presale.unpause();
        bool _pausedAfter = presale.paused();
        assert(!_pausedAfter);
        vm.stopPrank();
    }

    function addPhaseOne() internal {
        uint256 _price = 1 * 1e16; // 0.01
        uint256 _maxTokens = 99999 * 1e18;
        uint256 _minPurchase = 1 * 1e18;
        uint256 _maxPurchase = 1000 * 1e18;
        bool _useWhitelist = true;
        uint256 _startTime = block.timestamp + 1000;
        uint256 _endTime = block.timestamp  + 2000;

        presale.addPhase(_price, _maxTokens, _minPurchase, _maxPurchase, _useWhitelist, _startTime, _endTime);
    }

    function addPhaseTwo() internal {
        uint256 _price = 15 * 1e16; // 0.15
        uint256 _maxTokens = 2000000 * 1e18;
        uint256 _minPurchase = 2 * 1e18;
        uint256 _maxPurchase = 1000 * 1e18;
        bool _useWhitelist = true;
        uint256 _startTime = block.timestamp + 2001;
        uint256 _endTime = block.timestamp  + 3000;

        presale.addPhase(_price, _maxTokens, _minPurchase, _maxPurchase, _useWhitelist, _startTime, _endTime);
    }

    function addPhaseThree() internal {
        uint256 _price = 3 * 1e16; // 0.3
        uint256 _maxTokens = 2000000 * 1e18;
        uint256 _minPurchase = 3 * 1e18;
        uint256 _maxPurchase = 1000 * 1e18;
        bool _useWhitelist = false;
        uint256 _startTime = block.timestamp + 3001;
        uint256 _endTime = block.timestamp  + 5000;

        presale.addPhase(_price, _maxTokens, _minPurchase, _maxPurchase, _useWhitelist, _startTime, _endTime);
    }

    function testDeployedSuccess() external view {
        assert(address(presale) != address(0));
        uint256 _balance = ERC20(tokenToSell).balanceOf(address(presale));
        assert(_balance == amountTokenToFund);
    }

    function testAddPhaseNotOwner() external {
        vm.startPrank(randomUser);
        vm.expectRevert();
        addPhaseOne();

        vm.stopPrank();
    }

    function testAddPhaseRevertsPriceCantBeLessThanZero() external {
        vm.startPrank(deployer);

        uint256 _price = 0;
        uint256 _maxTokens = 99999 * 1e18;
        uint256 _minPurchase = 1 * 1e18;
        uint256 _maxPurchase = 10000 * 1e18;
        bool _useWhitelist = true;
        uint256 _startTime = 1000;
        uint256 _endTime = _startTime + 1000;

        vm.expectRevert("The price cannot be less than 0");
        presale.addPhase(_price, _maxTokens, _minPurchase, _maxPurchase, _useWhitelist, _startTime, _endTime);

        vm.stopPrank();
    }

    function testAddPhaseRevertsMaxTokensHaveToBeMoreThanZero() external {
        vm.startPrank(deployer);

        uint256 _price = 1;
        uint256 _maxTokens = 0 * 1e18;
        uint256 _minPurchase = 1 * 1e18;
        uint256 _maxPurchase = 10000 * 1e18;
        bool _useWhitelist = true;
        uint256 _startTime = 1000;
        uint256 _endTime = _startTime + 1000;

        vm.expectRevert("The _maxTokens have to be more than 0");
        presale.addPhase(_price, _maxTokens, _minPurchase, _maxPurchase, _useWhitelist, _startTime, _endTime);

        vm.stopPrank();
    }

    function testAddPhaseRevertsMinPurchaseHaveToBeMoreThanZero() external {
        vm.startPrank(deployer);

        uint256 _price = 1;
        uint256 _maxTokens = 2000000 * 1e18;
        uint256 _minPurchase = 0 * 1e18;
        uint256 _maxPurchase = 10000 * 1e18;
        bool _useWhitelist = true;
        uint256 _startTime = 1000;
        uint256 _endTime = _startTime + 1000;

        vm.expectRevert("The _minPurchase have to be more than 0");
        presale.addPhase(_price, _maxTokens, _minPurchase, _maxPurchase, _useWhitelist, _startTime, _endTime);

        vm.stopPrank();
    }

    function testAddPhaseRevertsMaxPurchaseHaveToBeMoreThatMinPurchase() external {
        vm.startPrank(deployer);

        uint256 _price = 1;
        uint256 _maxTokens = 2000000 * 1e18;
        uint256 _minPurchase = 10 * 1e18;
        uint256 _maxPurchase = 9 * 1e18;
        bool _useWhitelist = true;
        uint256 _startTime = 1000;
        uint256 _endTime = _startTime + 1000;

        vm.expectRevert("The _maxPurchase have to be more that _minPurchase");
        presale.addPhase(_price, _maxTokens, _minPurchase, _maxPurchase, _useWhitelist, _startTime, _endTime);

        vm.stopPrank();
    }

    function testAddPhaseRevertsStartTimeHaveToBeMoreThatBlockTimestamp() external {
        vm.startPrank(deployer);
        vm.roll(blockToUse);

        uint256 _price = 1;
        uint256 _maxTokens = 2000000 * 1e18;
        uint256 _minPurchase = 1 * 1e18;
        uint256 _maxPurchase = 10000 * 1e18;
        bool _useWhitelist = true;
        uint256 _startTime = 1000;
        uint256 _endTime = _startTime + 1000;

        vm.expectRevert("The _startTime have to be more that block.timestamp");
        presale.addPhase(_price, _maxTokens, _minPurchase, _maxPurchase, _useWhitelist, _startTime, _endTime);

        vm.stopPrank();
    }

    function testAddPhaseRevertsEndTimeHaveToBeMoreThatStartTime() external {
        vm.startPrank(deployer);
        vm.roll(blockToUse);

        uint256 _price = 1;
        uint256 _maxTokens = 2000000 * 1e18;
        uint256 _minPurchase = 1 * 1e18;
        uint256 _maxPurchase = 10000 * 1e18;
        bool _useWhitelist = true;
        uint256 _startTime = block.timestamp + 1000;
        uint256 _endTime = _startTime;

        vm.expectRevert("The _endTime have to be more that _startTime");
        presale.addPhase(_price, _maxTokens, _minPurchase, _maxPurchase, _useWhitelist, _startTime, _endTime);

        vm.stopPrank();
    }

    function testAddPhaseSuccess() external {
        vm.startPrank(deployer);
        vm.roll(blockToUse);
        uint256 _previousEndTimeSale = presale.endTimeSale();
        assert(_previousEndTimeSale == 0);
        addPhaseOne();
        Presale.Phase memory _phase = presale.getPhase(0);

        uint256 _newEndTimeSale = presale.endTimeSale();
        assert(_newEndTimeSale == _phase.endTime);

        vm.stopPrank();
    }

    function testAddPhaseRevertsPhaseOverlaps() external {
        vm.startPrank(deployer);
        vm.roll(blockToUse);
        addPhaseOne();

        uint256 _price = 2;
        uint256 _maxTokens = 2000000 * 1e18;
        uint256 _minPurchase = 1 * 1e18;
        uint256 _maxPurchase = 10000 * 1e18;
        bool _useWhitelist = true;
        uint256 _startTime = block.timestamp + 500;
        uint256 _endTime = _startTime + 2501;

        vm.expectRevert("This phase overlaps with other");
        presale.addPhase(_price, _maxTokens, _minPurchase, _maxPurchase, _useWhitelist, _startTime, _endTime);

        vm.stopPrank();
    }

    function testModifyStartTimeNotOwner() external {
        vm.startPrank(deployer);
        addPhaseOne();
        vm.stopPrank();

        vm.startPrank(randomUser);
        uint256 _startTime = block.timestamp + 100;
        vm.expectRevert();
        presale.modifyStartTime(0, _startTime);

        vm.stopPrank();
    }

    function testModifyStartTimeRevertsPhaseNotExists() external {
        vm.startPrank(deployer);
        vm.roll(blockToUse);
        addPhaseOne();

        uint256 _startTime = block.timestamp + 500;
        vm.expectRevert("The phase does not exist");
        presale.modifyStartTime(2, _startTime);

        vm.stopPrank();
    }
    function testModifyStartTimeRevertsHaveToBeMoreThatBlockTimestamp() external {
        vm.startPrank(deployer);
        vm.roll(blockToUse);
        addPhaseOne();

        uint256 _startTime = block.timestamp - 1;
        vm.expectRevert("The _startTime have to be more that block.timestamp");
        presale.modifyStartTime(0, _startTime);

        vm.stopPrank();
    }
    function testModifyStartTimeRevertsHaveToBeLessThatEndTime() external {
        vm.startPrank(deployer);
        vm.roll(blockToUse);
        addPhaseOne();

        Presale.Phase memory _phase = presale.getPhase(0);
        uint256 _startTime = _phase.endTime;
        vm.expectRevert("The _startTime have to be less that endTime");
        presale.modifyStartTime(0, _startTime);

        vm.stopPrank();
    }
    function testModifyStartTimeRevertsPhaseOverlaps() external {
        vm.startPrank(deployer);
        vm.roll(blockToUse);
        addPhaseOne();
        addPhaseTwo();

        Presale.Phase memory _phase = presale.getPhase(0);
        uint256 _startTime = _phase.endTime - 1;
        vm.expectRevert("This phase overlaps with other");
        presale.modifyStartTime(1, _startTime);

        vm.stopPrank();
    }
    
    function testModifyStartTimeSuccess() external {
        vm.startPrank(deployer);
        vm.roll(blockToUse);
        addPhaseOne();
        addPhaseTwo();
        
        Presale.Phase memory _phase = presale.getPhase(0);
        uint256 _startTime = _phase.startTime + 5;
        presale.modifyStartTime(0, _startTime);

        Presale.Phase memory _modifiedPhase = presale.getPhase(0);
        assert(_phase.startTime != _modifiedPhase.startTime);
        assert(_modifiedPhase.startTime == _startTime);

        vm.stopPrank();
    }

    function testModifyEndTimeNotOwner() external {
        vm.roll(blockToUse);

        vm.startPrank(deployer);
        addPhaseOne();
        vm.stopPrank();

        vm.startPrank(randomUser);
        uint256 _endTime = block.timestamp + 5000;
        vm.expectRevert();
        presale.modifyEndTime(0, _endTime);

        vm.stopPrank();
    }

    function testModifyEndTimePhaseDoesNotExists() external {
        vm.startPrank(deployer);
        vm.roll(blockToUse);

        uint256 _endTime = block.timestamp - 1;
        vm.expectRevert("The phase does not exist");
        presale.modifyEndTime(1, _endTime);

        vm.stopPrank();
    }

    function testModifyEndTimeHaveToBeMoreThatStartTime() external {
        vm.startPrank(deployer);
        vm.roll(blockToUse);
        addPhaseOne();
        Presale.Phase memory _phase = presale.getPhase(0);

        uint256 _endTime = _phase.startTime;
        vm.expectRevert("The _endTime have to be more that startTime");
        presale.modifyEndTime(0, _endTime);

        vm.stopPrank();
    }

    function testModifyEndTimePhaseOverlaps() external {
        vm.startPrank(deployer);
        vm.roll(blockToUse);
        addPhaseOne();
        addPhaseTwo();

        Presale.Phase memory _phase = presale.getPhase(0);
        uint256 _endTime = _phase.endTime + 2;
        vm.expectRevert("This phase overlaps with other");
        presale.modifyEndTime(0, _endTime);

        vm.stopPrank();
    }

    function testModifyEndTimeSuccess() external {
        vm.startPrank(deployer);
        vm.roll(blockToUse);
        addPhaseOne();
        addPhaseTwo();

        Presale.Phase memory _phase = presale.getPhase(0);
        uint256 _endTime = _phase.endTime - 2;
        presale.modifyEndTime(0, _endTime);

        Presale.Phase memory _modifiedPhase = presale.getPhase(0);
        assert(_phase.endTime != _modifiedPhase.endTime);
        assert(_modifiedPhase.endTime == _endTime);

        vm.stopPrank();
    }

    function testModifyEndTimeSuccessDecreaseEndTimeSale() external {
        vm.startPrank(deployer);
        vm.roll(blockToUse);
        addPhaseOne();
        addPhaseTwo();
        Presale.Phase memory _phase = presale.getPhase(1);
        uint256 _previousEndTimeSale = presale.endTimeSale();

        assert(_previousEndTimeSale == _phase.endTime);

        uint256 _endTime = _phase.endTime - 2;
        presale.modifyEndTime(1, _endTime);
        Presale.Phase memory _modifiedPhase = presale.getPhase(1);
        uint256 _newTimeSale = presale.endTimeSale();

        assert(_phase.endTime != _modifiedPhase.endTime);
        assert(_modifiedPhase.endTime == _endTime);
        assert(_newTimeSale == _endTime);

        vm.stopPrank();
    }

    function testModifyEndTimeSuccessIncreaseEndTimeSale() external {
        vm.startPrank(deployer);
        vm.roll(blockToUse);
        addPhaseOne();
        addPhaseTwo();

        Presale.Phase memory _phase = presale.getPhase(1);
        uint256 _previousEndTimeSale = presale.endTimeSale();
        assert(_previousEndTimeSale == _phase.endTime);

        uint256 _endTime = _phase.endTime + 2;
        presale.modifyEndTime(1, _endTime);
        Presale.Phase memory _modifiedPhase = presale.getPhase(1);
        uint256 _newTimeSale = presale.endTimeSale();

        assert(_phase.endTime != _modifiedPhase.endTime);
        assert(_modifiedPhase.endTime == _endTime);
        assert(_newTimeSale == _endTime);

        vm.stopPrank();
    }

    function testDeletePhaseDoesNotExists() external {
        vm.startPrank(deployer);
        vm.roll(blockToUse);

        vm.expectRevert("The phase does not exist");
        presale.deletePhase(0);

        vm.stopPrank();
    }

    function testDeletePhaseAlreadyDeleted() external {
        vm.startPrank(deployer);
        vm.roll(blockToUse);
        addPhaseOne();

        presale.deletePhase(0);
        vm.expectRevert("The phase is already deleted");
        presale.deletePhase(0);

        vm.stopPrank();
    }

    function testDeletePhaseSuccess() external {
        vm.startPrank(deployer);
        vm.roll(blockToUse);
        addPhaseOne();

        presale.deletePhase(0);

        vm.stopPrank();
    }

    function testDeletePhaseSuccessRecalculateSaleTimes() external {
        vm.startPrank(deployer);
        vm.roll(blockToUse);
        addPhaseOne();
        addPhaseTwo();

        Presale.Phase memory _phase1 = presale.getPhase(0);
        Presale.Phase memory _phase2 = presale.getPhase(1);
        uint256 _previousEndTimeSale = presale.endTimeSale();
        assert(_previousEndTimeSale == _phase2.endTime);

        presale.deletePhase(1);

        uint256 _newEndTimeSale = presale.endTimeSale();
        assert(_newEndTimeSale == _phase1.endTime);

        vm.stopPrank();
    }

    function testChangeTreasuryNotOwner() external {
        vm.startPrank(randomUser);
        vm.expectRevert();
        presale.changeTreasury(randomUser);
        vm.stopPrank();
    }

    function testChangeTreasuryAddressZero() external {
        vm.startPrank(deployer);
        vm.expectRevert("Invalid address");
        presale.changeTreasury(address(0));
        vm.stopPrank();
    }

    function testChangeTreasurySuccess() external {
        vm.startPrank(deployer);

        address _treasuryBefore = presale.treasury();
        presale.changeTreasury(randomUser);
        address _treasuryAfter = presale.treasury();

        assert(_treasuryAfter != _treasuryBefore);
        assert(_treasuryAfter == randomUser);
        vm.stopPrank();
    }

    function testAddToWhitelistNotOwner() external {
        vm.startPrank(randomUser);
        vm.expectRevert();
        presale.addToWhitelist(0, vm.addr(2));
        vm.stopPrank();
    }

    function testAddToWhitelistPhaseDoesNotExist() external {
        vm.startPrank(deployer);
        vm.expectRevert("The phase does not exist");
        presale.addToWhitelist(0, randomUser);
        vm.stopPrank();
    }

    function testAddToWhitelistPhaseNotUseWhitelist() external {
        vm.startPrank(deployer);
        addPhaseThree();

        Presale.Phase memory _phase = presale.getPhase(0);
        assert(!_phase.useWhitelist);
        vm.expectRevert("This phase does not use whitelist");
        presale.addToWhitelist(0, randomUser);

        vm.stopPrank();
    }

    function testAddToWhitelistSuccess() external {
        vm.startPrank(deployer);
        addPhaseOne();
        uint256 _id = 0;

        Presale.Phase memory _phase = presale.getPhase(_id);
        assert(_phase.useWhitelist);
        presale.addToWhitelist(_id, randomUser);
        bool _userWhitelisted = presale.whitelistPhases(_id, randomUser);
        assert(_userWhitelisted);
        
        vm.stopPrank();
    }

    function testRemoveFromWhitelistNotOwner() external {
        vm.startPrank(randomUser);
        vm.expectRevert();
        presale.removeFromWhitelist(0, vm.addr(2));
        vm.stopPrank();
    }

    function testRemoveFromWhitelistPhaseDoesNotExist() external {
        vm.startPrank(deployer);
        vm.expectRevert("The phase does not exist");
        presale.removeFromWhitelist(0, randomUser);
        vm.stopPrank();
    }

    function testRemoveFromWhitelistPhaseNotUseWhitelist() external {
        vm.startPrank(deployer);
        addPhaseThree();

        Presale.Phase memory _phase = presale.getPhase(0);
        assert(!_phase.useWhitelist);
        vm.expectRevert("This phase does not use whitelist");
        presale.removeFromWhitelist(0, randomUser);

        vm.stopPrank();
    }

    function testRemoveFromWhitelistSuccess() external {
        vm.startPrank(deployer);
        addPhaseOne();
        uint256 _id = 0;

        Presale.Phase memory _phase = presale.getPhase(_id);
        assert(_phase.useWhitelist);
        presale.addToWhitelist(_id, randomUser);
        bool _userWhitelistedBefore = presale.whitelistPhases(_id, randomUser);
        assert(_userWhitelistedBefore);

        presale.removeFromWhitelist(_id, randomUser);
        bool _userWhitelistedAfter = presale.whitelistPhases(_id, randomUser);
        assert(!_userWhitelistedAfter);
        
        vm.stopPrank();
    }

    function testBuyTokensWithStablePaused() external {
        vm.startPrank(deployer);
        addPhaseOne();
        presale.pause();
        vm.expectRevert("The contract is paused");
        presale.buyTokensWithStable(usdc, 1, 0);

        vm.stopPrank();
    }

    function testBuyTokensWithStableNoPhases() external {
        vm.startPrank(randomUserWithUsdc);
        vm.expectRevert("No phases to buy");
        presale.buyTokensWithStable(usdc, 1, 0);
        vm.stopPrank();
    }

    function testBuyTokensWithStableNoActivePhase() external {
        vm.startPrank(deployer);
        addPhaseOne();
        addPhaseTwo();
        vm.roll(blockToUse);
        vm.stopPrank();

        vm.startPrank(randomUserWithUsdc);
        vm.expectRevert();
        presale.buyTokensWithStable(usdc, 1, 1);

        vm.stopPrank();
    }

    function testBuyTokensWithStableNotExpectedPhase() external {
        vm.startPrank(deployer);
        addPhaseOne();
        addPhaseTwo();
        vm.stopPrank();

        Presale.Phase memory _phase1 = presale.getPhase(0);
        vm.warp(_phase1.startTime);

        vm.startPrank(randomUserWithUsdc);
        vm.expectRevert();
        presale.buyTokensWithStable(usdc, 1, 1);

        vm.stopPrank();
    }

    function testBuyTokensWithStableInvalidTokenPayment() external {
        vm.startPrank(deployer);
        addPhaseOne();
        addPhaseTwo();
        vm.stopPrank();

        Presale.Phase memory _phase1 = presale.getPhase(0);
        vm.warp(_phase1.startTime);

        vm.startPrank(randomUserWithUsdc);
        vm.expectRevert("Invalid token payment");
        presale.buyTokensWithStable(usds, 1, 0);

        vm.stopPrank();
    }

    function testBuyTokensWithStableNotEnoughAllowance() external {
        vm.startPrank(deployer);
        addPhaseOne();
        addPhaseTwo();
        vm.stopPrank();

        Presale.Phase memory _phase1 = presale.getPhase(0);
        vm.warp(_phase1.startTime);

        vm.startPrank(randomUserWithUsdc);
        vm.expectRevert("Not enough allowance");
        presale.buyTokensWithStable(usdc, 1, 0);

        vm.stopPrank();
    }

    function testBuyTokensWithStableNotEnoughBalance() external {
        vm.startPrank(deployer);
        addPhaseOne();
        vm.stopPrank();

        Presale.Phase memory _phase1 = presale.getPhase(0);
        vm.warp(_phase1.startTime);

        vm.startPrank(randomUserWithUsdc);
        uint256 _balance = IERC20(usdc).balanceOf(randomUserWithUsdc);

        IERC20(usdc).approve(address(presale), _balance + 1 * 1e6);

        vm.expectRevert("Not enough balance");
        presale.buyTokensWithStable(usdc, _balance + 1 * 1e6, 0);

        vm.stopPrank();
    }

    function testBuyTokensWithStableNotWhitelisted() external {
        vm.startPrank(deployer);
        addPhaseOne();
        vm.stopPrank();

        Presale.Phase memory _phase = presale.getPhase(0);
        vm.warp(_phase.startTime);

        vm.startPrank(randomUserWithUsdc);
        uint256 _balance = IERC20(usdc).balanceOf(randomUserWithUsdc);

        IERC20(usdc).approve(address(presale), _balance);

        vm.expectRevert("Not whitelisted");
        presale.buyTokensWithStable(usdc, _balance, 0);

        vm.stopPrank();
    }

    function testBuyTokensWithStableInsufficientAmount() external {
        vm.startPrank(deployer);
        addPhaseTwo();
        presale.addToWhitelist(0, randomUserWithUsdc);
        vm.stopPrank();

        Presale.Phase memory _phase1 = presale.getPhase(0);
        vm.warp(_phase1.startTime);

        vm.startPrank(randomUserWithUsdc);
        uint256 _balance = IERC20(usdc).balanceOf(randomUserWithUsdc);

        IERC20(usdc).approve(address(presale), _balance);

        vm.expectRevert();
        presale.buyTokensWithStable(usdc, 1 * 1e6, 0);

        vm.stopPrank();
    }

    function testBuyTokensWithStableMaxPurchaseExceeded() external {
        vm.startPrank(deployer);
        addPhaseTwo();
        presale.addToWhitelist(0, randomUserWithUsdc);
        vm.stopPrank();

        Presale.Phase memory _phase1 = presale.getPhase(0);
        vm.warp(_phase1.startTime);

        vm.startPrank(randomUserWithUsdc);
        uint256 _balance = IERC20(usdc).balanceOf(randomUserWithUsdc);

        IERC20(usdc).approve(address(presale), _balance);

        vm.expectRevert();
        presale.buyTokensWithStable(usdc, 10001 * 1e6, 0);

        vm.stopPrank();
    }

    function testBuyTokensWithStableMaxTokensPerPhaseSurpassed() external {
        vm.startPrank(deployer);
        addPhaseOne();
        presale.addToWhitelist(0, randomUserWithUsdc);
        vm.stopPrank();

        Presale.Phase memory _phase1 = presale.getPhase(0);
        vm.warp(_phase1.startTime);

        vm.startPrank(randomUserWithUsdc);
        uint256 _balance = IERC20(usdc).balanceOf(randomUserWithUsdc);

        IERC20(usdc).approve(address(presale), _balance);

        vm.expectRevert();
        presale.buyTokensWithStable(usdc, 1000 * 1e6, 0);

        vm.stopPrank();
    }

    function testBuyTokensWithStableSuccess() external {
        vm.startPrank(deployer);
        addPhaseOne();
        presale.addToWhitelist(0, randomUserWithUsdc);
        vm.stopPrank();

        Presale.Phase memory _phase1 = presale.getPhase(0);
        vm.warp(_phase1.startTime);

        vm.startPrank(randomUserWithUsdc);
        uint256 _balanceUserUsdcBefore = IERC20(usdc).balanceOf(randomUserWithUsdc);
        uint256 _balanceDeveloperUsdcBefore = IERC20(usdc).balanceOf(presale.DEVELOPER());
        uint256 _balanceTreasuryUsdcBefore = IERC20(usdc).balanceOf(presale.treasury());
        uint256 _tokensToClaimBefore = presale.userTotalTokensToClaim(randomUserWithUsdc);
        assert(_tokensToClaimBefore == 0);

        uint256 _balanceToBuy = 999 * 1e6;
        uint256 _expectedTokens = _balanceToBuy * 10 ** (18 - 6) * 1e18 / _phase1.price;
        IERC20(usdc).approve(address(presale), _balanceToBuy);

        presale.buyTokensWithStable(usdc, _balanceToBuy, 0);


        uint256 _balanceUserUsdcAfter = IERC20(usdc).balanceOf(randomUserWithUsdc);
        uint256 _balanceDeveloperUsdcAfter = IERC20(usdc).balanceOf(presale.DEVELOPER());
        uint256 _balanceTreasuryUsdcAfter = IERC20(usdc).balanceOf(presale.treasury());
        assert(_balanceUserUsdcBefore - _balanceUserUsdcAfter == _balanceToBuy);
        assert(_balanceDeveloperUsdcAfter == _balanceDeveloperUsdcBefore + _balanceToBuy * presale.FEETODEVELOPER() / 1000);
        assert(_balanceTreasuryUsdcAfter == _balanceTreasuryUsdcBefore + _balanceToBuy - _balanceToBuy * presale.FEETODEVELOPER() / 1000);

        uint256 _tokensToClaimAfter = presale.userTotalTokensToClaim(randomUserWithUsdc);
        assert(_tokensToClaimAfter == _expectedTokens);
        vm.stopPrank();
    }

    function testBuyTokensWithEtherNoPhases() external {
        vm.startPrank(randomUserWithUsdc);
        vm.expectRevert("No phases to buy");
        presale.buyTokensWithEther(0);
        vm.stopPrank();
    }

    function testBuyTokensWithEtherNoActivePhase() external {
        vm.startPrank(deployer);
        addPhaseOne();
        addPhaseTwo();
        vm.roll(blockToUse);
        vm.stopPrank();

        vm.startPrank(randomUserWithUsdc);
        vm.expectRevert();
        presale.buyTokensWithEther(1);

        vm.stopPrank();
    }

    function testBuyTokensWithEtherNotExpectedPhase() external {
        vm.startPrank(deployer);
        addPhaseOne();
        addPhaseTwo();
        vm.stopPrank();

        Presale.Phase memory _phase1 = presale.getPhase(0);
        vm.warp(_phase1.startTime);

        vm.startPrank(randomUserWithUsdc);
        vm.expectRevert();
        presale.buyTokensWithEther(1);

        vm.stopPrank();
    }

    function testBuyTokensWithEtherNotWhitelisted() external {
        vm.startPrank(deployer);
        addPhaseOne();
        vm.stopPrank();

        Presale.Phase memory _phase = presale.getPhase(0);
        vm.warp(_phase.startTime);

        vm.startPrank(randomUserWithUsdc);

        vm.expectRevert("Not whitelisted");
        presale.buyTokensWithEther(0);

        vm.stopPrank();
    }

    function testBuyTokensWithEtherInsufficientAmount() external {
        vm.startPrank(deployer);
        addPhaseOne();
        presale.addToWhitelist(0, randomUserWithUsdc);
        vm.stopPrank();

        Presale.Phase memory _phase = presale.getPhase(0);
        vm.warp(_phase.startTime);
        vm.deal(randomUserWithUsdc, 1 ether);

        vm.startPrank(randomUserWithUsdc);

        uint256 _amountToBuy = 0.00001 ether;
        vm.expectRevert();
        presale.buyTokensWithEther{value: _amountToBuy}(0);

        vm.stopPrank();
    }

    function testBuyTokensWithEtherMaxPurchaseExceeded() external {
        vm.startPrank(deployer);
        addPhaseOne();
        presale.addToWhitelist(0, randomUserWithUsdc);
        vm.stopPrank();

        Presale.Phase memory _phase = presale.getPhase(0);
        vm.warp(_phase.startTime);
        vm.deal(randomUserWithUsdc, 1 ether);

        vm.startPrank(randomUserWithUsdc);

        uint256 _amountToBuy = 0.5 ether;
        vm.expectRevert();
        presale.buyTokensWithEther{value: _amountToBuy}(0);

        vm.stopPrank();
    }

    function testBuyTokensWithEtherMaxTokensPerPhaseSurpassed() external {
        vm.startPrank(deployer);
        addPhaseOne();
        presale.addToWhitelist(0, randomUserWithUsdc);
        presale.addToWhitelist(0, randomUser);
        vm.stopPrank();

        Presale.Phase memory _phase = presale.getPhase(0);
        vm.warp(_phase.startTime);
        vm.deal(randomUserWithUsdc, 1 ether);
        vm.deal(randomUser, 1 ether);
        uint256 _amountToBuy = 0.2 ether;

        vm.startPrank(randomUser);
        presale.buyTokensWithEther{value: _amountToBuy}(0);
        vm.stopPrank();


        vm.startPrank(randomUserWithUsdc);
        vm.expectRevert();
        presale.buyTokensWithEther{value: _amountToBuy}(0);
        vm.stopPrank();
    }

    function testBuyTokensWithEtherSuccess() external {
        vm.startPrank(deployer);
        addPhaseOne();
        presale.addToWhitelist(0, randomUserWithUsdc);
        vm.stopPrank();

        Presale.Phase memory _phase = presale.getPhase(0);
        vm.warp(_phase.startTime);
        vm.deal(randomUserWithUsdc, 1 ether);

        uint256 _balanceEtherUserBefore = randomUserWithUsdc.balance;
        uint256 _balanceEtherDeveloperBefore = presale.DEVELOPER().balance;
        uint256 _balanceEtherTreasuryBefore = presale.treasury().balance;
        uint256 _tokensToClaimBefore = presale.userTotalTokensToClaim(randomUserWithUsdc);
        assert(_tokensToClaimBefore == 0);

        vm.startPrank(randomUserWithUsdc);

        uint256 _amountToBuy = 0.1 ether;
        uint256 _etherPrice = presale.getEtherPrice();
        uint256 _expectedTokens = _amountToBuy * _etherPrice / _phase.price;
        presale.buyTokensWithEther{value: _amountToBuy}(0);

        uint256 _balanceEtherUserAfter = randomUserWithUsdc.balance;
        uint256 _balanceEtherDeveloperAfter = presale.DEVELOPER().balance;
        uint256 _balanceEtherTreasuryAfter = presale.treasury().balance;

        assert(_balanceEtherUserBefore - _balanceEtherUserAfter == _amountToBuy);
        assert(_balanceEtherDeveloperAfter == _balanceEtherDeveloperBefore + _amountToBuy * presale.FEETODEVELOPER() / 1000);
        assert(_balanceEtherTreasuryAfter == _balanceEtherTreasuryBefore + _amountToBuy - _amountToBuy * presale.FEETODEVELOPER() / 1000);

        uint256 _tokensToClaimAfter = presale.userTotalTokensToClaim(randomUserWithUsdc);
        assert(_tokensToClaimAfter == _expectedTokens);

        vm.stopPrank();
    }

    function testClaimSaleHasNotStarted() external {
        vm.startPrank(randomUser);
        vm.deal(randomUser, 1 ether);
        vm.expectRevert("The sale has not started yet");
        presale.claim();
        vm.stopPrank();
    }

    function testClaimTheSaleHasNotEnded() external {
        vm.startPrank(deployer);
        addPhaseOne();
        vm.stopPrank();

        Presale.Phase memory _phase = presale.getPhase(0);
        vm.warp(_phase.startTime);

        vm.startPrank(randomUser);
        vm.deal(randomUser, 1 ether);
        vm.expectRevert("The sale has not ended");
        presale.claim();
        vm.stopPrank();
    }

    function testClaimNothingToClaim() external {
        vm.startPrank(deployer);
        addPhaseOne();
        vm.stopPrank();

        Presale.Phase memory _phase = presale.getPhase(0);
        vm.warp(_phase.endTime + 1);

        vm.startPrank(randomUser);
        vm.deal(randomUser, 1 ether);
        vm.expectRevert("Nothing to claim");
        presale.claim();
        vm.stopPrank();
    }

    function testClaimNotEnoughTokensInContract() external {
        vm.startPrank(deployer);
        addPhaseOne();
        presale.addToWhitelist(0, randomUser);
        vm.stopPrank();

        Presale.Phase memory _phase = presale.getPhase(0);
        vm.warp(_phase.startTime);

        vm.startPrank(randomUser);
        vm.deal(randomUser, 1 ether);
        presale.buyTokensWithEther{value: 0.1 ether}(0);
        vm.stopPrank();

        uint256 _contractTokenBalance = IERC20(tokenToSell).balanceOf(address(presale));

        vm.startPrank(deployer);
        presale.withdrawEmergency(_contractTokenBalance - 500);
        vm.stopPrank();

        assert(IERC20(tokenToSell).balanceOf(address(presale)) == 500);

        vm.startPrank(randomUser);
        vm.warp(presale.endTimeSale() + 1);
        vm.expectRevert("Not enough tokens to claim in the contract");
        presale.claim();
        vm.stopPrank();
    }

    function testClaimSuccess() external {
        vm.startPrank(deployer);
        addPhaseOne();
        presale.addToWhitelist(0, randomUser);
        vm.stopPrank();

        Presale.Phase memory _phase = presale.getPhase(0);
        vm.warp(_phase.startTime);

        uint256 _amountToBuy = 0.1 ether;
        uint256 _etherPrice = presale.getEtherPrice();
        uint256 _expectedTokens = _amountToBuy * _etherPrice / _phase.price;

        uint256 _userTokenBalanceBefore = IERC20(tokenToSell).balanceOf(randomUser);
        assert(_userTokenBalanceBefore == 0);

        vm.startPrank(randomUser);
        vm.deal(randomUser, 1 ether);
        presale.buyTokensWithEther{value: _amountToBuy}(0);

        vm.warp(presale.endTimeSale() + 1);
        presale.claim();

        uint256 _userTokenBalanceAfter = IERC20(tokenToSell).balanceOf(randomUser);
        assert(_userTokenBalanceAfter == _expectedTokens);
        assert(presale.userTotalTokensToClaim(randomUser) == 0);
        vm.stopPrank();
    }

    function testWithdrawEmergencyNotEnoughTokens() external {
        vm.startPrank(deployer);
        vm.expectRevert("Not enough tokens to withdraw in the contract");
        presale.withdrawEmergency(amountTokenToFund + 1);
        vm.stopPrank();
    }

    function testWithdrawSuccess() external {
        vm.startPrank(deployer);
        uint256 _contractTokenBalanceBefore = IERC20(tokenToSell).balanceOf(address(presale));

        uint256 _amountToWithdraw = 500 * 1e18;
        presale.withdrawEmergency(_amountToWithdraw);
        uint256 _contractTokenBalanceAfter = IERC20(tokenToSell).balanceOf(address(presale));
        assert(_contractTokenBalanceBefore - _contractTokenBalanceAfter == _amountToWithdraw);

        vm.stopPrank();
    }


}