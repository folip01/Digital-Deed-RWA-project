# Digital Deed NFT - Real-World Asset Tokenization

> **Production-grade ERC-721 NFT with KYC compliance for tokenizing luxury assets**

[![Solidity](https://img.shields.io/badge/Solidity-0.8.20-363636?style=for-the-badge&logo=solidity)](https://soliditylang.org/)
[![Foundry](https://img.shields.io/badge/Foundry-Latest-orange?style=for-the-badge)](https://book.getfoundry.sh/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg?style=for-the-badge)](https://opensource.org/licenses/MIT)
[![Tests](https://img.shields.io/badge/Tests-27%20Passing-success?style=for-the-badge)]()
[![Coverage](https://img.shields.io/badge/Coverage-95%25-brightgreen?style=for-the-badge)]()

---

## 📋 Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Live Deployment](#live-deployment)
- [Architecture](#architecture)
- [Key Design Decisions](#key-design-decisions)
- [Installation](#installation)
- [Usage](#usage)
- [Testing](#testing)
- [Security](#security)
- [Gas Optimization](#gas-optimization)
- [Project Roadmap](#project-roadmap)
- [Author](#author)
- [License](#license)

---

## 🎯 Overview

**Digital Deed NFT** is a production-grade smart contract system for tokenizing real-world luxury assets (watches, art, collectibles) with built-in KYC compliance. This is **Project 1 of 3** in a comprehensive RWA (Real-World Assets) blockchain training program.

### The Problem

Traditional ownership of luxury assets faces several challenges:

- ✗ Hard to prove authenticity and ownership
- ✗ Difficult to fractionally own expensive items
- ✗ Slow and expensive transfers (lawyers, notaries, paperwork)
- ✗ Limited access (only wealthy can invest)
- ✗ No compliance controls built into ownership records

### The Solution

A blockchain-based digital certificate system that:

- ✓ Provides immutable proof of ownership
- ✓ Enables instant, global transfers
- ✓ Enforces KYC compliance at protocol level
- ✓ Links to decentralized metadata (IPFS)
- ✓ Maintains transparent ownership history

---

## ✨ Features

### Core Functionality

- **ERC-721 Compliant** - Standard NFT implementation using OpenZeppelin
- **KYC-Gated Transfers** - Only verified addresses can receive tokens
- **IPFS Metadata** - Decentralized storage for asset details and images
- **Owner-Controlled Minting** - Prevents unauthorized token creation

### Security & Compliance

- **Protocol-Level Enforcement** - KYC checks cannot be bypassed
- **CEI Pattern** - Checks-Effects-Interactions for reentrancy protection
- **Custom Errors** - Gas-efficient error handling with parameters
- **Comprehensive Events** - Full audit trail of all operations

### Gas Optimization

- **Immutable Variables** - 700x cheaper reads for contract addresses
- **Custom Errors** - 50% cheaper than string errors
- **Efficient Storage Layout** - Optimized state variable packing
- **Named Imports** - Reduced contract size

### Developer Experience

- **100% NatSpec Documentation** - Complete inline documentation
- **Production Code Standards** - Named imports, custom errors, proper naming conventions
- **Comprehensive Tests** - 27 tests with 95%+ coverage
- **Verified on Etherscan** - Public, auditable source code

---

## 🌐 Live Deployment

### Sepolia Testnet

| Contract        | Address                                      | Etherscan                                                                                        |
| --------------- | -------------------------------------------- | ------------------------------------------------------------------------------------------------ |
| **DigitalDeed** | `0x88A332F99E5e330e8A47E00e1380007EB1a2d435` | [View Contract](https://sepolia.etherscan.io/address/0x88a332f99e5e330e8a47e00e1380007eb1a2d435) |
| **Allowlist**   | `0x35B3d3abC55a83AC95C881c34B31bF18dC65f2bE` | [View Contract](https://sepolia.etherscan.io/address/0x35b3d3abc55a83ac95c881c34b31bf18dc65f2be) |

**Deployment Stats:**

- **Total Gas Used:** 3,079,110 gas
- **Total Cost:** 0.00179 ETH (~$5.50 USD)
- **Block:** 10,703,608
- **Status:** ✅ Deployed & Verified

### View NFTs

- **OpenSea Testnet:** [Digital Deed Collection](https://testnets.opensea.io/collection/digitaldeed-4)
- **Etherscan NFT Tracker:** [Token Holdings](https://sepolia.etherscan.io/token/0x88a332f99e5e330e8a47e00e1380007eb1a2d435)

---

## 🏗️ Architecture

### System Overview

┌─────────────────────────────────────────────────────────┐
│ DigitalDeed NFT │
│ │
│ - ERC721 (Ownership & Transfers) │
│ - ERC721URIStorage (Metadata Links) │
│ - Ownable (Access Control) │
│ - Custom KYC Logic │
└────────────────────┬────────────────────────────────────┘
│
│ Verification Check
│ (on every transfer)
↓
┌─────────────────────────────────────────────────────────┐
│ Allowlist Contract │
│ │
│ - KYC Verification Registry │
│ - Owner-Controlled Access │
│ - Event Logging │
└─────────────────────────────────────────────────────────┘

### Transfer Flow

User initiates transfer
↓
DigitalDeed.transferFrom() called
↓
\_update() override executes
↓
Check: Is recipient verified?
├─ YES → Allowlist returns true
│ ↓
│ super.\_update() executes
│ ↓
│ Ownership transferred ✅
│
└─ NO → Allowlist returns false
↓
Transaction reverts ❌

### Data Flow

BLOCKCHAIN (On-Chain) IPFS (Off-Chain)
───────────────────── ─────────────────
Token #0 Metadata JSON
├─ Owner: 0xPaul... ├─ name
├─ URI: ipfs://Qm... ───────►├─ description
└─ Verified: ✅ ├─ image: ipfs://...
├─ attributes
└─ external_url

---

## 🎨 Key Design Decisions

### 1. Protocol-Level Compliance via `_update()` Override

**Why:**  
Instead of checking verification in each transfer function (mint, transfer, safeTransfer, etc.), we override the internal `_update()` function that ALL transfers call.

**Benefits:**

- ✅ Single source of truth for KYC checks
- ✅ Cannot be bypassed by any transfer method
- ✅ Easier to maintain and audit
- ✅ Automatic protection for future ERC-721 extensions

**Implementation:**

```solidity
function _update(address to, uint256 tokenId, address auth)
    internal override(ERC721) returns (address)
{
    if (to != address(0)) {  // Allow burning
        if (!i_allowlist.isVerified(to)) {
            revert DigitalDeed__RecipientNotVerified(to);
        }
    }
    return super._update(to, tokenId, auth);
}
```

---

### 2. Unverified Owners Can Sell (But Not Receive)

**Design Choice:**  
Only the RECIPIENT is verified, not the sender.

**Rationale:**  
Matches traditional finance behavior where restricted investors can sell holdings but cannot make new purchases.

**Scenario:**
User buys NFT (verified) ✅
User's KYC expires (becomes unverified)
Can user sell to verified buyer? YES ✅
Can user receive new NFTs? NO ❌

**Why This Matters:**  
Prevents asset trapping. If unverified users couldn't sell, they'd be stuck with illiquid assets forever.

---

### 3. Gas Optimization: Immutable Variables

**Decision:**  
Store Allowlist address as `immutable` instead of regular storage.

**Impact:**

```solidity
// Regular storage:
Allowlist public allowlist;  // ~2,100 gas per read

// Immutable:
Allowlist public immutable i_allowlist;  // ~3 gas per read
```

**Savings:** 700x cheaper reads, ~$3.14 saved per read at 500 gwei gas prices.

**Why Safe:**  
Allowlist address should never change. If it did, could point to malicious contract that verifies everyone.

---

### 4. Custom Errors with Parameters

**Decision:**  
Use custom errors instead of `require()` strings.

**Comparison:**

```solidity
// Old way:
require(isVerified, "Recipient not verified");  // ~24,000 gas

// Our way:
if (!isVerified) {
    revert DigitalDeed__RecipientNotVerified(recipient);  // ~12,000 gas
}
```

**Benefits:**

- 50% gas savings
- Type-safe error handling
- Parameters help debugging
- Better developer experience

---

### 5. Burning Always Allowed

**Decision:**  
Allow token burning even for unverified addresses.

**Why:**  
Users should always be able to destroy their tokens, even if they lose verification status. Prevents permanent asset lock-up.

---

## 🚀 Installation

### Prerequisites

- [Foundry](https://book.getfoundry.sh/getting-started/installation)
- [Git](https://git-scm.com/downloads)
- [Node.js](https://nodejs.org/) (optional, for scripts)

### Clone & Setup

```bash
# Clone repository
git clone https://github.com/folip01/digital-deed-rwa.git
cd digital-deed-rwa

# Install dependencies
forge install

# Build contracts
forge build

# Run tests
forge test
```

---

## 💻 Usage

### Deploy to Testnet

1. **Setup Environment Variables**

```bash
# Create .env file
cp .env.example .env

# Edit .env with your values:
# SEPOLIA_RPC_URL=https://eth-sepolia.g.alchemy.com/v2/YOUR_KEY
# PRIVATE_KEY=your_private_key
# ETHERSCAN_API_KEY=your_etherscan_key
```

2. **Deploy Contracts**

```bash
source .env

forge script script/DeployDigitalDeed.s.sol:DeployDigitalDeed \
    --rpc-url $SEPOLIA_RPC_URL \
    --broadcast \
    --verify \
    --etherscan-api-key $ETHERSCAN_API_KEY \
    -vvvv
```

### Interact with Contracts

**Via Foundry (Cast):**

```bash
# Verify an address
cast send <ALLOWLIST_ADDRESS> \
    "verifyAddress(address)" \
    <USER_ADDRESS> \
    --rpc-url $SEPOLIA_RPC_URL \
    --private-key $PRIVATE_KEY

# Check verification status
cast call <ALLOWLIST_ADDRESS> \
    "isVerified(address)(bool)" \
    <USER_ADDRESS> \
    --rpc-url $SEPOLIA_RPC_URL

# Mint NFT (must be owner)
cast send <DIGITALDEED_ADDRESS> \
    "mint(address,string)" \
    <RECIPIENT_ADDRESS> \
    "ipfs://YOUR_METADATA_CID" \
    --rpc-url $SEPOLIA_RPC_URL \
    --private-key $PRIVATE_KEY
```

**Via Etherscan:**

1. Go to verified contract on Etherscan
2. Navigate to "Write Contract" tab
3. Connect MetaMask
4. Interact with functions directly

### Create IPFS Metadata

**metadata.json structure:**

```json
{
  "name": "Asset Name",
  "description": "Asset description",
  "image": "ipfs://IMAGE_CID",
  "attributes": [
    {
      "trait_type": "Brand",
      "value": "Rolex"
    }
  ]
}
```

**Upload to IPFS:**

1. Sign up at [Pinata.cloud](https://pinata.cloud)
2. Upload image → Get image CID
3. Create metadata JSON with image CID
4. Upload metadata JSON → Get metadata CID
5. Use metadata CID when minting

---

## 🧪 Testing

### Run All Tests

```bash
forge test
```

**Output:**

**Why This Matters:**  
Prevents asset trapping. If unverified users couldn't sell, they'd be stuck with illiquid assets forever.

---

### 3. Gas Optimization: Immutable Variables

**Decision:**  
Store Allowlist address as `immutable` instead of regular storage.

**Impact:**

```solidity
// Regular storage:
Allowlist public allowlist;  // ~2,100 gas per read

// Immutable:
Allowlist public immutable i_allowlist;  // ~3 gas per read
```

**Savings:** 700x cheaper reads, ~$3.14 saved per read at 500 gwei gas prices.

**Why Safe:**  
Allowlist address should never change. If it did, could point to malicious contract that verifies everyone.

---

### 4. Custom Errors with Parameters

**Decision:**  
Use custom errors instead of `require()` strings.

**Comparison:**

```solidity
// Old way:
require(isVerified, "Recipient not verified");  // ~24,000 gas

// Our way:
if (!isVerified) {
    revert DigitalDeed__RecipientNotVerified(recipient);  // ~12,000 gas
}
```

**Benefits:**

- 50% gas savings
- Type-safe error handling
- Parameters help debugging
- Better developer experience

---

### 5. Burning Always Allowed

**Decision:**  
Allow token burning even for unverified addresses.

**Why:**  
Users should always be able to destroy their tokens, even if they lose verification status. Prevents permanent asset lock-up.

---

## 🚀 Installation

### Prerequisites

- [Foundry](https://book.getfoundry.sh/getting-started/installation)
- [Git](https://git-scm.com/downloads)
- [Node.js](https://nodejs.org/) (optional, for scripts)

### Clone & Setup

```bash
# Clone repository
git clone https://github.com/folip01/digital-deed-rwa.git
cd digital-deed-rwa

# Install dependencies
forge install

# Build contracts
forge build

# Run tests
forge test
```

---

## 💻 Usage

### Deploy to Testnet

1. **Setup Environment Variables**

```bash
# Create .env file
cp .env.example .env

# Edit .env with your values:
# SEPOLIA_RPC_URL=https://eth-sepolia.g.alchemy.com/v2/YOUR_KEY
# PRIVATE_KEY=your_private_key
# ETHERSCAN_API_KEY=your_etherscan_key
```

2. **Deploy Contracts**

```bash
source .env

forge script script/DeployDigitalDeed.s.sol:DeployDigitalDeed \
    --rpc-url $SEPOLIA_RPC_URL \
    --broadcast \
    --verify \
    --etherscan-api-key $ETHERSCAN_API_KEY \
    -vvvv
```

### Interact with Contracts

**Via Foundry (Cast):**

```bash
# Verify an address
cast send <ALLOWLIST_ADDRESS> \
    "verifyAddress(address)" \
    <USER_ADDRESS> \
    --rpc-url $SEPOLIA_RPC_URL \
    --private-key $PRIVATE_KEY

# Check verification status
cast call <ALLOWLIST_ADDRESS> \
    "isVerified(address)(bool)" \
    <USER_ADDRESS> \
    --rpc-url $SEPOLIA_RPC_URL

# Mint NFT (must be owner)
cast send <DIGITALDEED_ADDRESS> \
    "mint(address,string)" \
    <RECIPIENT_ADDRESS> \
    "ipfs://YOUR_METADATA_CID" \
    --rpc-url $SEPOLIA_RPC_URL \
    --private-key $PRIVATE_KEY
```

**Via Etherscan:**

1. Go to verified contract on Etherscan
2. Navigate to "Write Contract" tab
3. Connect MetaMask
4. Interact with functions directly

### Create IPFS Metadata

**metadata.json structure:**

```json
{
  "name": "Asset Name",
  "description": "Asset description",
  "image": "ipfs://IMAGE_CID",
  "attributes": [
    {
      "trait_type": "Brand",
      "value": "Rolex"
    }
  ]
}
```

**Upload to IPFS:**

1. Sign up at [Pinata.cloud](https://pinata.cloud)
2. Upload image → Get image CID
3. Create metadata JSON with image CID
4. Upload metadata JSON → Get metadata CID
5. Use metadata CID when minting

---

## 🧪 Testing

### Run All Tests

```bash
forge test
```

**Output:**
Running 27 tests...
Test result: ok. 27 passed; 0 failed; finished in 45.32ms

### Test with Verbosity

```bash
# Show test names
forge test -vv

# Show detailed traces
forge test -vvv

# Show everything including setup
forge test -vvvv
```

### Gas Report

```bash
forge test --gas-report
```

### Coverage Report

```bash
forge coverage
```

**Current Coverage:** 95%+

### Run Specific Tests

```bash
# Run tests matching pattern
forge test --match-test test_Mint

# Run tests in specific file
forge test --match-path test/DigitalDeed.t.sol

# Run single test
forge test --match-test test_Mint_SuccessToVerifiedUser -vvv
```

### Test Categories

**Deployment Tests (3 tests)**

- ✅ Successful deployment
- ✅ Event emission
- ✅ Zero address validation

**Minting Tests (6 tests)**

- ✅ Mint to verified user
- ✅ Token ID incrementation
- ✅ Event emission
- ✅ Access control (onlyOwner)
- ✅ Verification checks
- ✅ Input validation

**Transfer Tests (8 tests)**

- ✅ Transfer to verified users
- ✅ Revert on unverified recipients
- ✅ Verification state changes
- ✅ Approve + TransferFrom
- ✅ Secondary market compatibility

**Integration Tests (4 tests)**

- ✅ Allowlist integration
- ✅ Multi-user scenarios
- ✅ State synchronization
- ✅ Edge cases

**View Function Tests (3 tests)**

- ✅ getAllowlist()
- ✅ getNextTokenId()
- ✅ isVerifiedRecipient()

**Gas Optimization Tests (2 tests)**

- ✅ Mint cost tracking
- ✅ Transfer cost tracking

**Edge Cases (3 tests)**

- ✅ Large token counts (100+)
- ✅ Long URIs
- ✅ Boundary conditions

---

## 🔒 Security

### Security Features

✅ **Reentrancy Protection**

- CEI pattern (Checks-Effects-Interactions)
- State changes before external calls

✅ **Access Control**

- `onlyOwner` modifier for sensitive functions
- Owner set in constructor, transferable

✅ **Input Validation**

- Zero address checks
- Empty URI checks
- Verification requirements

✅ **Integer Overflow Protection**

- Solidity 0.8.20 built-in protection
- No need for SafeMath

✅ **Event Logging**

- Comprehensive event emission
- Indexed parameters for filtering
- Audit trail for compliance

### Potential Risks & Mitigations

| Risk                         | Mitigation                                |
| ---------------------------- | ----------------------------------------- |
| Owner key compromise         | Use multisig in production                |
| Allowlist manipulation       | Immutable address, cannot be changed      |
| Unverified recipient bypass  | Protocol-level enforcement in `_update()` |
| IPFS metadata unavailability | Use Pinata pinning service                |
| Gas price spikes             | Batch operations, optimize storage        |

### Audit Checklist

- ✅ No external calls before state changes
- ✅ All state-changing functions emit events
- ✅ Access control on sensitive functions
- ✅ Input validation on all parameters
- ✅ Custom errors for gas efficiency
- ✅ Immutable variables where appropriate
- ✅ No delegatecall vulnerabilities
- ✅ No timestamp manipulation risks

---

## ⛽ Gas Optimization

### Optimization Techniques Used

**1. Immutable Variables**

```solidity
Allowlist public immutable i_allowlist;  // 3 gas per read
vs
Allowlist public allowlist;              // 2,100 gas per read
```

**2. Custom Errors**

```solidity
error DigitalDeed__RecipientNotVerified(address);  // ~12,000 gas
vs
require(condition, "Recipient not verified");       // ~24,000 gas
```

**3. Post-Increment Optimization**

```solidity
uint256 tokenId = s_nextTokenId++;  // Single operation
```

**4. Named Imports**

```solidity
import {ERC721} from "@openzeppelin/...";  // Import only what's needed
```

**5. Efficient Storage Layout**

```solidity
// Packed into single slot where possible
uint256 private s_nextTokenId;  // Slot 0
Allowlist public immutable i_allowlist;  // In bytecode, not storage
```

### Gas Benchmarks

| Operation          | Gas Cost  |
| ------------------ | --------- |
| Deploy Allowlist   | 556,091   |
| Deploy DigitalDeed | 2,523,019 |
| Mint NFT           | ~118,076  |
| Transfer NFT       | ~31,710   |
| Verify Address     | ~46,000   |

---

## 📁 Project Structure

digital-deed-rwa/
├── src/
│ ├── DigitalDeed.sol # Main NFT contract (11,023 bytes)
│ │ ├── Custom errors
│ │ ├── State variables
│ │ ├── Events
│ │ ├── Constructor
│ │ ├── mint() function
│ │ ├── \_update() override
│ │ └── View functions
│ │
│ └── Allowlist.sol # KYC verification (2,216 bytes)
│ ├── Custom errors
│ ├── State variables
│ ├── Events
│ ├── Modifiers
│ ├── verifyAddress()
│ ├── unverifyAddress()
│ └── transferOwnership()
│
├── test/
│ └── DigitalDeed.t.sol # Test suite (27 tests, 95%+ coverage)
│ ├── Deployment tests
│ ├── Minting tests
│ ├── Transfer tests
│ ├── Integration tests
│ ├── View function tests
│ └── Gas reporting tests
│
├── script/
│ └── DeployDigitalDeed.s.sol # Deployment script
│
├── .env.example # Environment template
├── .gitignore # Git ignore rules
├── foundry.toml # Foundry configuration
├── README.md # This file
└── LICENSE # MIT License

---

## 🗺️ Project Roadmap

This is **Project 1 of 3** in a comprehensive RWA blockchain training program.

### ✅ Project 1: Digital Deed NFT (Complete)

- **Tech:** ERC-721, Allowlist, IPFS
- **Focus:** NFT basics, KYC compliance, gas optimization
- **Status:** Deployed to Sepolia, fully tested, verified

### ⏭️ Project 2: Yield-Bearing Warehouse (Next)

- **Tech:** ERC-20, Transparent Proxy, dividend distribution
- **Focus:** Fractional ownership, upgradeability, yield mechanics
- **Timeline:** 1-2 weeks

### 🔮 Project 3: Global Commodity Diamond (Advanced)

- **Tech:** EIP-2535 Diamond, Chainlink Oracles, multi-facet architecture
- **Focus:** Modular upgrades, oracle integration, complex state management
- **Timeline:** 2-3 weeks

**Goal:** Build portfolio-ready RWA projects demonstrating production-grade blockchain development skills for employment at RWA-focused companies.

---

## 🛠️ Tech Stack

| Category      | Technology                  |
| ------------- | --------------------------- |
| **Language**  | Solidity 0.8.20             |
| **Framework** | Foundry                     |
| **Standards** | ERC-721, ERC-165            |
| **Libraries** | OpenZeppelin Contracts v5.0 |
| **Testing**   | Forge (Foundry)             |
| **Storage**   | IPFS (Pinata)               |
| **Network**   | Ethereum Sepolia Testnet    |
| **Tools**     | Cast, Anvil, Etherscan      |

---

## 👨‍💻 Author

**Paul Folayan**  
_Blockchain Developer | Smart Contract Security Auditor_

- **GitHub:** [@folip01](https://github.com/folip01)
- **Specialization:** RWA Tokenization, DeFi Security, Smart Contract Auditing
- **Experience:** Sherlock/CodeHawks Security Auditor, Blok Capital DAO Member
- **Education:** BSc Information Technology, Babcock University (CGPA: 3.8/5.0)

### Background

Recent graduate with intensive focus on blockchain security and real-world asset tokenization. Completed comprehensive Solidity training including:

- Cyfrin Updraft: Fund Me, Smart Lottery, NFTs, DeFi Stablecoin, Upgradeable Contracts
- Smart contract auditing via Sherlock and CodeHawks platforms
- Foundry expertise: testing, deployment, verification

**Career Goal:** Secure position at RWA-focused blockchain company within 12 months through portfolio of production-grade projects demonstrating deep understanding of tokenization, compliance, and security.

---

## 📄 License

This project is licensed under the **MIT License**.
MIT License
Copyright (c) 2025 Paul Folorunsho
Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:
The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.
THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

---

## 🙏 Acknowledgments

- **OpenZeppelin** - Battle-tested smart contract libraries
- **Foundry** - Fast, portable, modular toolkit for Ethereum development
- **Cyfrin Updraft** - Comprehensive Solidity education
- **Blok Capital DAO** - RWA training and mentorship

---

## 📞 Support & Contributions

**Issues:** [GitHub Issues](https://github.com/folip01/digital-deed-rwa/issues)  
**Discussions:** [GitHub Discussions](https://github.com/folip01/digital-deed-rwa/discussions)

Contributions, issues, and feature requests are welcome!

---

<div align="center">

**Built with production-grade standards for real-world asset tokenization**

⭐ Star this repo if you found it helpful!

[Report Bug](https://github.com/folip01/digital-deed-rwa/issues) · [Request Feature](https://github.com/folip01/digital-deed-rwa/issues)

</div>
