# Token Presale Contract

Multi-phase ERC-20 token presale system with whitelist support and multiple payment options implemented in Solidity.

## 📋 Overview

This project implements a flexible and secure token presale platform designed for ERC-20 token launches. The system supports multiple presale phases with customizable parameters, whitelist functionality, and accepts payments in ETH, USDC, and USDT. Each phase can have unique pricing, purchase limits, and timing configurations, making it ideal for structured token distribution campaigns.

## ✨ Features

- ✅ Multi-phase presale system with customizable parameters
- ✅ Multiple payment methods (ETH, USDC, USDT)
- ✅ Chainlink price oracle integration for ETH payments
- ✅ Whitelist support per phase
- ✅ Flexible purchase limits (min/max per phase)
- ✅ Time-based phase activation
- ✅ Phase overlap prevention
- ✅ Claim system for purchased tokens
- ✅ Emergency pause functionality
- ✅ Developer fee distribution (0.5%)
- ✅ Events for operation tracking

## 🏗️ Smart Contract Details

### Presale.sol

Main contract that handles the multi-phase token presale with comprehensive controls and safety features.

**State Variables:**
- `tokenToSell`: Address of the ERC-20 token being sold
- `usdc` / `usdt`: Stablecoin payment token addresses
- `treasury`: Address receiving the presale funds
- `aggregatorAddress`: Chainlink price oracle for ETH/USD conversion
- `currentPhase`: Index of the currently active phase
- `endTimeSale`: Timestamp when the entire presale ends
- `phases[]`: Array of Phase structs containing all phase configurations
- `FEETODEVELOPER`: Constant fee percentage (0.5%)
- `DEVELOPER`: Constant address receiving developer fees

**Phase Structure:**
```solidity
struct Phase {
    uint256 price;           // Token price in USD (18 decimals)
    uint256 maxTokens;       // Maximum tokens available in phase
    uint256 soldTokens;      // Tokens sold in current phase
    uint256 minPurchase;     // Minimum purchase amount in USD
    uint256 maxPurchase;     // Maximum purchase amount in USD
    bool useWhitelist;       // Whether whitelist is required
    uint256 startTime;       // Phase start timestamp
    uint256 endTime;         // Phase end timestamp
    bool deleted;            // Soft delete flag
}
```

**Main Functions:**

```solidity
function addPhase(
    uint256 _price,
    uint256 _maxTokens,
    uint256 _minPurchase,
    uint256 _maxPurchase,
    bool _useWhitelist,
    uint256 _startTime,
    uint256 _endTime
) external onlyOwner
```
Creates a new presale phase with specified parameters. Prevents overlapping phases and validates all inputs.

```solidity
function buyTokensWithStable(
    address _tokenPayment,
    uint256 _tokenPaymentAmount,
    uint256 _expectedPhase
) external notPaused
```
Allows users to purchase tokens using USDC or USDT. Validates whitelist status, purchase limits, and token availability.

```solidity
function buyTokensWithEther(uint256 _expectedPhase) external payable notPaused
```
Allows users to purchase tokens using ETH. Uses Chainlink oracle for USD conversion.

```solidity
function claim() external notPaused
```
Allows users to claim their purchased tokens after the presale ends.

```solidity
function addToWhitelist(uint256 _id, address _user) external onlyOwner
```
Adds an address to a specific phase's whitelist.

```solidity
function modifyStartTime(uint256 _id, uint256 _startTime) external onlyOwner
```
Modifies the start time of a specific phase while preventing overlaps.

```solidity
function modifyEndTime(uint256 _id, uint256 _endTime) external onlyOwner
```
Modifies the end time of a specific phase and updates global sale end time.

```solidity
function deletePhase(uint256 _id) external onlyOwner
```
Soft deletes a phase and recalculates sale timing.

```solidity
function pause() external onlyOwner
```
Pauses all presale operations.

```solidity
function unpause() external onlyOwner
```
Resumes presale operations.

```solidity
function changeTreasury(address _newTreasury) external onlyOwner
```
Updates the treasury address receiving presale funds.

```solidity
function withdrawEmergency(uint256 _amount) external onlyOwner
```
Emergency withdrawal function for the contract owner.

**Internal Functions:**
- `getCurrentPhase()`: Returns the currently active phase index
- `getEtherPrice()`: Fetches ETH/USD price from Chainlink oracle
- `checkOverlappingPhases()`: Validates phase time ranges don't overlap
- `normalizeTo18()`: Normalizes token amounts to 18 decimals
- `_updatePhase()`: Updates the current active phase
- `_recalculateSaleTimes()`: Recalculates global sale end time

## 📝 Events

| Event | Description | Parameters |
|-------|-------------|------------|
| `TokensBought(address, uint256, uint256)` | Emitted when tokens are purchased | user, tokenAmountToReceive, tokenAmountSpent |
| `TokensClaimed(address, uint256)` | Emitted when tokens are claimed | user, tokenAmount |
| `PhaseCreated(uint256, uint256, uint256, uint256)` | Emitted when a new phase is created | id, price, startTime, endTime |
| `PhaseAdvanced(uint256)` | Emitted when the active phase changes | newPhase |

## 🔧 Installation & Setup

### Prerequisites

- [Foundry](https://book.getfoundry.sh/getting-started/installation) installed
- Git installed
- Node.js (optional, for additional tooling)

### Clone the Repository

```bash
git clone <repository-url>
cd presale
```

### Install Dependencies

```bash
forge install
```

This will install:
- OpenZeppelin Contracts (v5.x)
- Forge Standard Library

## 💻 Usage Guide

### Build the Project

Compile all smart contracts:

```bash
forge build
```

### Run Tests

Execute the complete test suite:

```bash
forge test
```

Run tests with verbosity:

```bash
forge test -vvv
```

Run specific test:

```bash
forge test --match-test testAddPhaseSuccess
```

### Deploy the Contract

Create a deployment script or use Foundry's scripting:

```bash
forge script script/Deploy.s.sol --rpc-url <RPC_URL> --private-key <PRIVATE_KEY> --broadcast
```

### Local Development

Start a local Anvil node:

```bash
anvil
```

Deploy to local network:

```bash
forge script script/Deploy.s.sol --rpc-url http://localhost:8545 --broadcast
```

### Gas Reports

Generate gas usage reports:

```bash
forge test --gas-report
```

## ⚙️ Configuration

### Constructor Parameters

When deploying the Presale contract, you'll need to provide:

| Parameter | Description | Example (Base Network) |
|-----------|-------------|------------------------|
| `_tokenToSell` | Address of the ERC-20 token to sell | Your token address |
| `_usdc` | USDC token address | `0x833589fCD6eDb6E08f4c7C32D4f71b54bdA02913` |
| `_usdt` | USDT token address | `0xfde4C96c8593536E31F229EA8f37b2ADa2699bb2` |
| `_aggregatorAddress` | Chainlink ETH/USD oracle address | `0x71041dddad3595F9CEd3DcCFBe3D1F4b0a16Bb70` |
| `_treasury` | Address to receive presale funds | Your treasury address |

### Phase Configuration

Each phase can be customized with:

- **Price**: Token price in USD (18 decimals, e.g., `1e16` = $0.01)
- **Max Tokens**: Total tokens available in the phase
- **Min Purchase**: Minimum purchase amount in USD (18 decimals)
- **Max Purchase**: Maximum purchase amount per user in USD (18 decimals)
- **Whitelist**: Boolean to enable/disable whitelist requirement
- **Start Time**: Unix timestamp for phase start
- **End Time**: Unix timestamp for phase end

Example phase configuration:

```solidity
presale.addPhase(
    1e16,              // $0.01 per token
    1000000 * 1e18,    // 1M tokens available
    10 * 1e18,         // $10 minimum
    10000 * 1e18,      // $10,000 maximum
    true,              // Whitelist enabled
    1735689600,        // Start: Jan 1, 2025
    1738368000         // End: Feb 1, 2025
);
```

### Environment Variables

Create a `.env` file for deployment:

```env
PRIVATE_KEY=your_private_key_here
RPC_URL=https://mainnet.base.org
ETHERSCAN_API_KEY=your_basescan_api_key
```

## 🛡️ Security Considerations

### Access Control
- Owner-only functions protected with `onlyOwner` modifier
- Pause mechanism for emergency situations
- Emergency withdrawal function for critical scenarios

### Input Validation
- Comprehensive validation of all phase parameters
- Phase overlap prevention
- Purchase limits enforcement
- Token availability checks

### Payment Security
- SafeERC20 library for secure token transfers
- Allowance and balance verification before transfers
- Proper handling of ETH transfers with success checks
- Reentrancy protection through state updates before external calls

### Price Oracle
- Integration with Chainlink for reliable ETH/USD pricing
- Price validation to prevent zero price scenarios
- Decimal normalization for accurate calculations

### Best Practices
- **Whitelist Management**: Carefully manage whitelist additions for phase security
- **Phase Timing**: Ensure phases don't overlap to prevent user confusion
- **Token Funding**: Fund contract with sufficient tokens before launching presale
- **Testing**: Thoroughly test all phases on testnet before mainnet deployment
- **Oracle Monitoring**: Monitor Chainlink oracle health and update if necessary
- **Pause Control**: Use pause functionality cautiously and only when necessary

### Recommendations
- Conduct a professional security audit before mainnet deployment
- Implement monitoring and alerting for contract events
- Set up multisig wallet for owner operations
- Test all edge cases in phase transitions
- Verify all addresses before deployment
- Consider implementing a timelock for critical operations

## 🛠️ Technology Stack

- **Solidity**: 0.8.30
- **Foundry**: Development framework and testing suite
- **OpenZeppelin Contracts**: Security standards
  - `Ownable`: Access control
  - `ERC20`: Token standard
  - `SafeERC20`: Secure token operations
- **Chainlink**: Price oracle integration
- **Base Network**: Primary deployment target (addresses configured for Base)

## 📄 License

MIT

## 👤 Author

peerezdev

---

**Note**: This contract is configured for Base network by default. Ensure you update oracle and stablecoin addresses when deploying to other networks.
