// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title Allowlist
 * @author Paul Folorunsho
 * @notice Manages KYC verification for addresses allowed to receive Digital Deed NFTs
 * @dev Simple access-controlled registry for address verification
 *
 * Key Features:
 * - Owner-controlled verification: Only owner can add/remove addresses
 * - Transparent state: Anyone can check verification status
 * - Event logging: All verification changes are logged on-chain
 * - Ownership transfer: Supports changing contract ownership
 *
 * Security Considerations:
 * - Owner address is critical - should be a multisig in production
 * - No batching to prevent gas limit issues
 * - Emits events for all state changes (compliance/audit trail)
 */
contract Allowlist {
    /*//////////////////////////////////////////////////////////////
                                 ERRORS
    //////////////////////////////////////////////////////////////*/

    /// @dev Thrown when caller is not the contract owner
    error Allowlist__NotOwner();

    /// @dev Thrown when trying to verify zero address
    error Allowlist__InvalidAddress();

    /// @dev Thrown when address is already verified
    error Allowlist__AlreadyVerified(address user);

    /// @dev Thrown when address is not currently verified
    error Allowlist__NotVerified(address user);

    /*//////////////////////////////////////////////////////////////
                            STATE VARIABLES
    //////////////////////////////////////////////////////////////*/

    /// @notice Address with administrative control over the Allowlist
    /// @dev Should be a multisig or governance contract in production
    address public s_owner;

    /// @notice Mapping of addresses to their verification status
    /// @dev true = verified (can receive NFTs), false = not verified
    mapping(address => bool) public s_isVerified;

    /*//////////////////////////////////////////////////////////////
                                 EVENTS
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Emitted when an address is added to the allowlist
     * @param user Address that was verified
     */
    event AddressVerified(address indexed user);

    /**
     * @notice Emitted when an address is removed from the allowlist
     * @param user Address that was unverified
     */
    event AddressUnverified(address indexed user);

    /**
     * @notice Emitted when contract ownership is transferred
     * @param previousOwner Address of the previous owner
     * @param newOwner Address of the new owner
     */
    event OwnershipTransferred(
        address indexed previousOwner,
        address indexed newOwner
    );

    /*//////////////////////////////////////////////////////////////
                               MODIFIERS
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Restricts function access to contract owner only
     * @dev Reverts with Allowlist__NotOwner if caller is not owner
     */
    modifier onlyOwner() {
        if (msg.sender != s_owner) {
            revert Allowlist__NotOwner();
        }
        _;
    }

    /*//////////////////////////////////////////////////////////////
                              CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Initializes the Allowlist with deployer as owner
     * @dev Sets msg.sender as initial owner and emits OwnershipTransferred event
     *
     * Emits:
     * - {OwnershipTransferred} from zero address to msg.sender
     */
    constructor() {
        s_owner = msg.sender;
        emit OwnershipTransferred(address(0), msg.sender);
    }

    /*//////////////////////////////////////////////////////////////
                          EXTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Adds an address to the allowlist
     * @param user Address to verify for NFT reception
     *
     * @dev CEI Pattern:
     *      1. Check: Validate address and current verification status
     *      2. Effect: Update state mapping
     *      3. Interact: Emit event
     *
     * Requirements:
     * - Caller must be owner
     * - Address cannot be zero
     * - Address must not already be verified
     *
     * Emits:
     * - {AddressVerified} when address is successfully added
     */
    function verifyAddress(address user) external onlyOwner {
        // CHECKS
        if (user == address(0)) {
            revert Allowlist__InvalidAddress();
        }
        if (s_isVerified[user]) {
            revert Allowlist__AlreadyVerified(user);
        }

        // EFFECTS
        s_isVerified[user] = true;

        // EVENTS
        emit AddressVerified(user);
    }

    /**
     * @notice Removes an address from the allowlist
     * @param user Address to unverify
     *
     * Requirements:
     * - Caller must be owner
     * - Address must currently be verified
     *
     * Emits:
     * - {AddressUnverified} when address is successfully removed
     */
    function unverifyAddress(address user) external onlyOwner {
        // CHECKS
        if (!s_isVerified[user]) {
            revert Allowlist__NotVerified(user);
        }

        // EFFECTS
        s_isVerified[user] = false;

        // EVENTS
        emit AddressUnverified(user);
    }

    /**
     * @notice Transfers ownership of the contract to a new address
     * @param newOwner Address of the new owner
     *
     * Requirements:
     * - Caller must be current owner
     * - New owner cannot be zero address
     *
     * Emits:
     * - {OwnershipTransferred} from old owner to new owner
     */
    function transferOwnership(address newOwner) external onlyOwner {
        // CHECKS
        if (newOwner == address(0)) {
            revert Allowlist__InvalidAddress();
        }

        // EFFECTS
        address oldOwner = s_owner;
        s_owner = newOwner;

        // EVENTS
        emit OwnershipTransferred(oldOwner, newOwner);
    }

    /*//////////////////////////////////////////////////////////////
                           VIEW FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Returns the current contract owner
     * @return Address of the owner
     */
    function owner() external view returns (address) {
        return s_owner;
    }

    /**
     * @notice Checks if an address is verified
     * @param user Address to check
     * @return true if verified, false otherwise
     */
    function isVerified(address user) external view returns (bool) {
        return s_isVerified[user];
    }
}
