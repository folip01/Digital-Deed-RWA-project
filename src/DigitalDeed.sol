// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {ERC721URIStorage} from "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {Allowlist} from "./Allowlist.sol";

/**
 * @title DigitalDeed
 * @author Paul Folayan
 * @notice NFT representing ownership of real-world luxury assets (watches, art, etc.)
 * @dev Implements ERC721 with compliance controls via Allowlist integration
 *
 * Key Features:
 * - KYC-gated transfers: Only verified addresses can receive tokens
 * - Metadata storage: Each token links to IPFS-hosted asset details
 * - Owner-controlled minting: Only contract owner can create new tokens
 * - Transfer restrictions: All transfers require recipient verification
 *
 * Security Considerations:
 * - Uses OpenZeppelin's audited ERC721 implementation
 * - Integrates external Allowlist contract for KYC compliance
 * - Overrides _update() to enforce transfer restrictions at protocol level
 * - Emits comprehensive events for off-chain tracking
 */
contract DigitalDeed is ERC721, ERC721URIStorage, Ownable {
    /*//////////////////////////////////////////////////////////////
                                 ERRORS
    //////////////////////////////////////////////////////////////*/

    /// @dev Thrown when attempting to mint/transfer to non-verified address
    error DigitalDeed__RecipientNotVerified(address recipient);

    /// @dev Thrown when token URI is empty string
    error DigitalDeed__EmptyTokenURI();

    /// @dev Thrown when attempting to set zero address as Allowlist
    error DigitalDeed__InvalidAllowlistAddress();

    /*//////////////////////////////////////////////////////////////
                            STATE VARIABLES
    //////////////////////////////////////////////////////////////*/

    /// @notice Address of the Allowlist contract used for KYC verification
    /// @dev Immutable after deployment to prevent manipulation
    Allowlist public immutable i_allowlist;

    /// @notice Counter for token IDs, increments with each mint
    /// @dev Starts at 0, uses prefix increment in mint function
    uint256 private s_nextTokenId;

    /*//////////////////////////////////////////////////////////////
                                 EVENTS
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Emitted when a new Digital Deed NFT is minted
     * @param recipient Address receiving the newly minted token
     * @param tokenId Unique identifier for the minted token
     * @param tokenURI IPFS URI containing token metadata
     */
    event DeedMinted(
        address indexed recipient,
        uint256 indexed tokenId,
        string tokenURI
    );

    /**
     * @notice Emitted when Allowlist contract address is set
     * @param allowlistAddress Address of the Allowlist contract
     */
    event AllowlistSet(address indexed allowlistAddress);

    /*//////////////////////////////////////////////////////////////
                              CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Initializes the DigitalDeed NFT contract
     * @param allowlistAddress Address of the deployed Allowlist contract
     * @dev Constructor chain:
     *      1. ERC721: Sets collection name and symbol
     *      2. Ownable: Sets deployer as initial owner
     *      3. Validates and stores Allowlist address
     *
     * @param allowlistAddress Cannot be zero address
     *
     * Emits:
     * - {AllowlistSet} when Allowlist address is set
     * - {OwnershipTransferred} from Ownable (deployer becomes owner)
     */
    constructor(
        address allowlistAddress
    ) ERC721("DigitalDeed", "DEED") Ownable(msg.sender) {
        // CHECKS: Input validation - Prevent zero address
        if (allowlistAddress == address(0)) {
            revert DigitalDeed__InvalidAllowlistAddress();
        }

        // EFFECTS: Type cast address to Allowlist contract type
        i_allowlist = Allowlist(allowlistAddress);

        // EVENTS: Emit event for off-chain tracking
        emit AllowlistSet(allowlistAddress);
    }

    /*//////////////////////////////////////////////////////////////
                          EXTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Mints a new Digital Deed NFT to a verified recipient
     * @param to Address to receive the newly minted token
     * @param uri IPFS URI pointing to token metadata (JSON)
     * @return tokenId The ID of the newly minted token
     *
     * @dev Minting Process (CEI Pattern):
     *      CHECKS:
     *      1. Verify recipient is on Allowlist (KYC check)
     *      2. Validate URI is not empty
     *
     *      EFFECTS:
     *      3. Increment token counter
     *
     *      INTERACTIONS:
     *      4. Mint token to recipient (ERC721)
     *      5. Set token metadata URI
     *      6. Emit minting event
     *
     * Requirements:
     * - Caller must be contract owner (onlyOwner modifier)
     * - Recipient must be verified on Allowlist
     * - URI must not be empty string
     *
     * Emits:
     * - {DeedMinted} with recipient, tokenId, and URI
     * - {Transfer} from ERC721 (from zero address to recipient)
     *
     * Security Notes:
     * - Uses _safeMint to prevent tokens sent to contracts without receiver
     * - CEI pattern prevents reentrancy
     */
    function mint(
        address to,
        string memory uri
    ) external onlyOwner returns (uint256) {
        // CHECKS: Input validation
        if (!i_allowlist.isVerified(to)) {
            revert DigitalDeed__RecipientNotVerified(to);
        }
        if (bytes(uri).length == 0) {
            revert DigitalDeed__EmptyTokenURI();
        }

        // EFFECTS: State changes
        uint256 tokenId = s_nextTokenId++;

        // INTERACTIONS: External calls
        _safeMint(to, tokenId);
        _setTokenURI(tokenId, uri);

        // EVENTS: Event emission (after state changes)
        emit DeedMinted(to, tokenId, uri);

        return tokenId;
    }

    /*//////////////////////////////////////////////////////////////
                           INTERNAL OVERRIDES
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Internal function called on all token transfers (including mints)
     * @param to Address receiving the token (zero address for burns)
     * @param tokenId ID of token being transferred
     * @param auth Address authorized to perform the transfer
     * @return from Address the token was transferred from
     * 
     * @dev Override Purpose:
     *      Enforce KYC compliance at the protocol level. This ensures that even
     *      direct transfers, marketplace sales, or other interactions MUST go
     *      through Allowlist verification.
     * 
     *      This is CRITICAL for RWA compliance - we can't rely on front-end
     *      checks or trust users to follow rules. The blockchain enforces it.
     * 
     * Transfer Flow:
     *      User calls transfer() → ERC721 calls _update() → Our override runs
     *      → Checks if recipient verified → Proceeds or reverts
     * 
     * Design Decision - Sender vs Recipient Verification:
     *      ✅ RECIPIENT must be verified (enforced)
     *      ✅ SENDER verification NOT required (intentional)
     *      
     *      Rationale: If a user becomes unverified (e.g., KYC expires, moves to
     *      restricted jurisdiction), they should still be able to SELL their assets
     *      to verified buyers. Restricting sends would trap users with illiquid assets.
     *      
     *      This matches traditional finance: restricted investors can sell holdings
     *      but cannot make new purchases.
     * 
     * Requirements:
     * - If `to` is not zero address (burning), must be verified on Allowlist
     * - Burning (to == address(0)) is always allowed
     * - Sender can be verified or unverified (no restriction)
     * 
     * Security:
     * - Prevents token transfers to unverified addresses at protocol level
     * - Cannot be bypassed via approve/transferFrom or any other mechanism
     * - Burning is allowed to enable token destruction if needed
     * - Unverified holders can exit positions (prevents asset trapping)
     */
    function _update(
        address to,
        uint256 tokenId,
        address auth
    ) internal override(ERC721) returns (address) {
        // Allow burning (transfer to zero address)
        // Otherwise require recipient verification
        // Note: No sender verification check (see design rationale above)
        if (to != address(0)) {
            if (!i_allowlist.isVerified(to)) {
                revert DigitalDeed__RecipientNotVerified(to);
            }
        }

        // Call parent implementation to execute transfer
        return super._update(to, tokenId, auth);
    }

    /**
     * @notice Returns the metadata URI for a given token
     * @param tokenId The token ID to query
     * @return The IPFS URI containing token metadata
     *
     * @dev Required override due to multiple inheritance (ERC721 + ERC721URIStorage)
     *      Both parent contracts implement tokenURI, so we must specify which to use.
     *      We use ERC721URIStorage's version because it provides per-token URI storage.
     */
    function tokenURI(
        uint256 tokenId
    ) public view override(ERC721, ERC721URIStorage) returns (string memory) {
        return super.tokenURI(tokenId);
    }

    /**
     * @notice Checks if contract implements a given interface
     * @param interfaceId The interface identifier to check
     * @return true if interface is supported, false otherwise
     *
     * @dev Required override due to multiple inheritance
     *      Part of ERC165 standard for interface detection
     */
    function supportsInterface(
        bytes4 interfaceId
    ) public view override(ERC721, ERC721URIStorage) returns (bool) {
        return super.supportsInterface(interfaceId);
    }

    /*//////////////////////////////////////////////////////////////
                           VIEW FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Returns the address of the Allowlist contract
     * @return Address of the Allowlist used for KYC verification
     * @dev Provided for transparency and off-chain verification
     */
    function getAllowlist() external view returns (address) {
        return address(i_allowlist);
    }

    /**
     * @notice Returns the next token ID that will be minted
     * @return The next available token ID
     * @dev Useful for front-ends to predict token IDs before minting
     */
    function getNextTokenId() external view returns (uint256) {
        return s_nextTokenId;
    }

    /**
     * @notice Checks if an address is verified to receive tokens
     * @param account Address to check verification status
     * @return true if address is verified, false otherwise
     * @dev Convenience function that wraps Allowlist.isVerified()
     */
    function isVerifiedRecipient(address account) external view returns (bool) {
        return i_allowlist.isVerified(account);
    }
}
