// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test, console2} from "forge-std/Test.sol";
import {DigitalDeed} from "../src/DigitalDeed.sol";
import {Allowlist} from "../src/Allowlist.sol";

/**
 * @title DigitalDeedTest
 * @author Paul Folorunsho
 * @notice Comprehensive test suite for DigitalDeed NFT contract
 * @dev Tests cover:
 *      - Deployment and initialization
 *      - Minting functionality (happy path + reverts)
 *      - Transfer restrictions
 *      - Access control
 *      - Event emissions
 *      - Integration with Allowlist
 *      - Edge cases
 */
contract DigitalDeedTest is Test {
    /*//////////////////////////////////////////////////////////////
                            STATE VARIABLES
    //////////////////////////////////////////////////////////////*/

    DigitalDeed public digitalDeed;
    Allowlist public allowlist;

    address public owner;
    address public verifiedUser;
    address public unverifiedUser;
    address public attacker;

    string constant SAMPLE_URI = "ipfs://QmTest123";
    string constant EMPTY_URI = "";

    /*//////////////////////////////////////////////////////////////
                                 EVENTS
    //////////////////////////////////////////////////////////////*/

    // DigitalDeed events
    event DeedMinted(
        address indexed recipient,
        uint256 indexed tokenId,
        string tokenURI
    );
    event AllowlistSet(address indexed allowlistAddress);

    // Allowlist events
    event AddressVerified(address indexed user);
    event AddressUnverified(address indexed user);

    // ERC721 events
    event Transfer(
        address indexed from,
        address indexed to,
        uint256 indexed tokenId
    );

    /*//////////////////////////////////////////////////////////////
                                SETUP
    //////////////////////////////////////////////////////////////*/

    function setUp() public {
        // Setup test addresses
        owner = address(this); // Test contract is owner
        verifiedUser = makeAddr("verifiedUser");
        unverifiedUser = makeAddr("unverifiedUser");
        attacker = makeAddr("attacker");

        // Deploy Allowlist
        allowlist = new Allowlist();

        // Deploy DigitalDeed with Allowlist address
        digitalDeed = new DigitalDeed(address(allowlist));

        // Verify initial user for tests
        allowlist.verifyAddress(verifiedUser);
    }

    /*//////////////////////////////////////////////////////////////
                        DEPLOYMENT TESTS
    //////////////////////////////////////////////////////////////*/

    function test_Deployment_Success() public {
        // Verify contract deployed correctly
        assertEq(digitalDeed.name(), "DigitalDeed");
        assertEq(digitalDeed.symbol(), "DEED");
        assertEq(digitalDeed.owner(), owner);
        assertEq(address(digitalDeed.getAllowlist()), address(allowlist));
        assertEq(digitalDeed.getNextTokenId(), 0);
    }

    function test_Deployment_EmitsAllowlistSetEvent() public {
        // Expect event on deployment
        vm.expectEmit(true, false, false, false);
        emit AllowlistSet(address(allowlist));

        // Deploy new instance
        new DigitalDeed(address(allowlist));
    }

    function test_Deployment_RevertsWithZeroAddress() public {
        // Expect custom error
        vm.expectRevert(
            DigitalDeed.DigitalDeed__InvalidAllowlistAddress.selector
        );

        // Try to deploy with zero address
        new DigitalDeed(address(0));
    }

    /*//////////////////////////////////////////////////////////////
                        MINTING TESTS - HAPPY PATH
    //////////////////////////////////////////////////////////////*/

    function test_Mint_SuccessToVerifiedUser() public {
        // Mint to verified user
        uint256 tokenId = digitalDeed.mint(verifiedUser, SAMPLE_URI);

        // Verify token minted correctly
        assertEq(tokenId, 0);
        assertEq(digitalDeed.ownerOf(tokenId), verifiedUser);
        assertEq(digitalDeed.tokenURI(tokenId), SAMPLE_URI);
        assertEq(digitalDeed.balanceOf(verifiedUser), 1);
        assertEq(digitalDeed.getNextTokenId(), 1);
    }

    function test_Mint_IncrementsTokenId() public {
        // Mint multiple tokens
        uint256 tokenId1 = digitalDeed.mint(verifiedUser, SAMPLE_URI);
        uint256 tokenId2 = digitalDeed.mint(verifiedUser, "ipfs://QmTest456");
        uint256 tokenId3 = digitalDeed.mint(verifiedUser, "ipfs://QmTest789");

        // Verify sequential token IDs
        assertEq(tokenId1, 0);
        assertEq(tokenId2, 1);
        assertEq(tokenId3, 2);
        assertEq(digitalDeed.getNextTokenId(), 3);
    }

    function test_Mint_EmitsCorrectEvents() public {
        // Expect Transfer event from ERC721
        vm.expectEmit(true, true, true, false);
        emit Transfer(address(0), verifiedUser, 0);

        // Expect DeedMinted event
        vm.expectEmit(true, true, false, true);
        emit DeedMinted(verifiedUser, 0, SAMPLE_URI);

        // Mint token
        digitalDeed.mint(verifiedUser, SAMPLE_URI);
    }

    /*//////////////////////////////////////////////////////////////
                        MINTING TESTS - REVERTS
    //////////////////////////////////////////////////////////////*/

    function test_Mint_RevertsWhenNotOwner() public {
        // Try to mint as non-owner
        vm.prank(attacker);
        vm.expectRevert();
        digitalDeed.mint(verifiedUser, SAMPLE_URI);
    }

    function test_Mint_RevertsWithUnverifiedRecipient() public {
        // Expect custom error with parameter
        vm.expectRevert(
            abi.encodeWithSelector(
                DigitalDeed.DigitalDeed__RecipientNotVerified.selector,
                unverifiedUser
            )
        );

        // Try to mint to unverified user
        digitalDeed.mint(unverifiedUser, SAMPLE_URI);
    }

    function test_Mint_RevertsWithEmptyURI() public {
        // Expect custom error
        vm.expectRevert(DigitalDeed.DigitalDeed__EmptyTokenURI.selector);

        // Try to mint with empty URI
        digitalDeed.mint(verifiedUser, EMPTY_URI);
    }

    /*//////////////////////////////////////////////////////////////
                        TRANSFER RESTRICTION TESTS
    //////////////////////////////////////////////////////////////*/

    function test_Transfer_SuccessToVerifiedUser() public {
        // Setup: Mint token and verify another user
        uint256 tokenId = digitalDeed.mint(verifiedUser, SAMPLE_URI);
        address anotherVerifiedUser = makeAddr("anotherVerified");
        allowlist.verifyAddress(anotherVerifiedUser);

        // Transfer from verifiedUser to anotherVerifiedUser
        vm.prank(verifiedUser);
        digitalDeed.transferFrom(verifiedUser, anotherVerifiedUser, tokenId);

        // Verify ownership changed
        assertEq(digitalDeed.ownerOf(tokenId), anotherVerifiedUser);
        assertEq(digitalDeed.balanceOf(verifiedUser), 0);
        assertEq(digitalDeed.balanceOf(anotherVerifiedUser), 1);
    }

    function test_Transfer_RevertsToUnverifiedUser() public {
        // Setup: Mint token
        uint256 tokenId = digitalDeed.mint(verifiedUser, SAMPLE_URI);

        // Expect revert when transferring to unverified user
        vm.prank(verifiedUser);
        vm.expectRevert(
            abi.encodeWithSelector(
                DigitalDeed.DigitalDeed__RecipientNotVerified.selector,
                unverifiedUser
            )
        );
        digitalDeed.transferFrom(verifiedUser, unverifiedUser, tokenId);
    }

    function test_Transfer_SuccessAfterRecipientVerification() public {
        // Setup: Mint token
        uint256 tokenId = digitalDeed.mint(verifiedUser, SAMPLE_URI);

        // Initially unverified user can't receive
        vm.prank(verifiedUser);
        vm.expectRevert();
        digitalDeed.transferFrom(verifiedUser, unverifiedUser, tokenId);

        // Verify the user
        allowlist.verifyAddress(unverifiedUser);

        // Now transfer should succeed
        vm.prank(verifiedUser);
        digitalDeed.transferFrom(verifiedUser, unverifiedUser, tokenId);

        assertEq(digitalDeed.ownerOf(tokenId), unverifiedUser);
    }

    // function test_Transfer_FailsAfterRecipientUnverification() public {
    //     // Setup: Verify both users and mint
    //     address tempVerified = makeAddr("tempVerified");
    //     allowlist.verifyAddress(tempVerified);
    //     uint256 tokenId = digitalDeed.mint(verifiedUser, SAMPLE_URI);

    //     // Transfer succeeds initially
    //     vm.prank(verifiedUser);
    //     digitalDeed.transferFrom(verifiedUser, tempVerified, tokenId);
    //     assertEq(digitalDeed.ownerOf(tokenId), tempVerified);

    //     // Unverify the user
    //     allowlist.unverifyAddress(tempVerified);

    //     // Transfer back should fail
    //     vm.prank(tempVerified);
    //     vm.expectRevert();
    //     digitalDeed.transferFrom(tempVerified, verifiedUser, tokenId);
    // }

    function test_Transfer_FailsAfterRecipientUnverification() public {
        // Setup: Verify both users and mint
        address tempVerified = makeAddr("tempVerified");
        allowlist.verifyAddress(tempVerified);
        uint256 tokenId = digitalDeed.mint(verifiedUser, SAMPLE_URI);

        // Transfer succeeds initially
        vm.prank(verifiedUser);
        digitalDeed.transferFrom(verifiedUser, tempVerified, tokenId);
        assertEq(digitalDeed.ownerOf(tokenId), tempVerified);

        // Unverify the user
        allowlist.unverifyAddress(tempVerified);

        // CORRECTED: Unverified owner CAN still transfer away their tokens
        // They just can't RECEIVE new tokens
        vm.prank(tempVerified);
        digitalDeed.transferFrom(tempVerified, verifiedUser, tokenId);

        // Verify transfer succeeded
        assertEq(digitalDeed.ownerOf(tokenId), verifiedUser);
        assertEq(digitalDeed.balanceOf(tempVerified), 0);
        assertEq(digitalDeed.balanceOf(verifiedUser), 1);
    }

    function test_Transfer_UnverifiedOwnerCannotReceiveNewTokens() public {
        // Setup: Verify user, mint token, then unverify
        address tempVerified = makeAddr("tempVerified");
        allowlist.verifyAddress(tempVerified);
        uint256 tokenId = digitalDeed.mint(verifiedUser, SAMPLE_URI);

        // Unverify tempVerified BEFORE receiving
        allowlist.unverifyAddress(tempVerified);

        // Now they CAN'T receive new tokens
        vm.prank(verifiedUser);
        vm.expectRevert(
            abi.encodeWithSelector(
                DigitalDeed.DigitalDeed__RecipientNotVerified.selector,
                tempVerified
            )
        );
        digitalDeed.transferFrom(verifiedUser, tempVerified, tokenId);
    }

    /*//////////////////////////////////////////////////////////////
                        APPROVE & TRANSFERFROM TESTS
    //////////////////////////////////////////////////////////////*/

    function test_ApproveAndTransfer_SuccessToVerifiedUser() public {
        // Setup: Mint and verify second user
        uint256 tokenId = digitalDeed.mint(verifiedUser, SAMPLE_URI);
        address verifiedOperator = makeAddr("verifiedOperator");
        allowlist.verifyAddress(verifiedOperator);

        // Approve operator
        vm.prank(verifiedUser);
        digitalDeed.approve(verifiedOperator, tokenId);

        // Operator transfers to themselves
        vm.prank(verifiedOperator);
        digitalDeed.transferFrom(verifiedUser, verifiedOperator, tokenId);

        assertEq(digitalDeed.ownerOf(tokenId), verifiedOperator);
    }

    function test_ApproveAndTransfer_RevertsToUnverifiedUser() public {
        // Setup: Mint token
        uint256 tokenId = digitalDeed.mint(verifiedUser, SAMPLE_URI);

        // Approve anyone
        vm.prank(verifiedUser);
        digitalDeed.approve(unverifiedUser, tokenId);

        // Transfer to unverified user fails
        vm.prank(unverifiedUser);
        vm.expectRevert();
        digitalDeed.transferFrom(verifiedUser, unverifiedUser, tokenId);
    }

    /*//////////////////////////////////////////////////////////////
                        VIEW FUNCTION TESTS
    //////////////////////////////////////////////////////////////*/

    function test_GetAllowlist_ReturnsCorrectAddress() public {
        assertEq(digitalDeed.getAllowlist(), address(allowlist));
    }

    function test_GetNextTokenId_UpdatesAfterMint() public {
        assertEq(digitalDeed.getNextTokenId(), 0);

        digitalDeed.mint(verifiedUser, SAMPLE_URI);
        assertEq(digitalDeed.getNextTokenId(), 1);

        digitalDeed.mint(verifiedUser, "ipfs://QmTest456");
        assertEq(digitalDeed.getNextTokenId(), 2);
    }

    function test_IsVerifiedRecipient_ReturnsCorrectStatus() public {
        assertTrue(digitalDeed.isVerifiedRecipient(verifiedUser));
        assertFalse(digitalDeed.isVerifiedRecipient(unverifiedUser));
    }

    /*//////////////////////////////////////////////////////////////
                        INTEGRATION TESTS
    //////////////////////////////////////////////////////////////*/

    function test_Integration_AllowlistChangeAffectsTransfers() public {
        // Mint to verified user
        uint256 tokenId = digitalDeed.mint(verifiedUser, SAMPLE_URI);

        // Verify another user
        allowlist.verifyAddress(unverifiedUser);

        // Transfer succeeds
        vm.prank(verifiedUser);
        digitalDeed.transferFrom(verifiedUser, unverifiedUser, tokenId);
        assertEq(digitalDeed.ownerOf(tokenId), unverifiedUser);

        // Unverify the user
        allowlist.unverifyAddress(unverifiedUser);

        // CORRECTED: Unverified owner CAN transfer away
        vm.prank(unverifiedUser);
        digitalDeed.transferFrom(unverifiedUser, verifiedUser, tokenId);
        assertEq(digitalDeed.ownerOf(tokenId), verifiedUser);

        // But CAN'T receive new tokens
        vm.prank(verifiedUser);
        vm.expectRevert(
            abi.encodeWithSelector(
                DigitalDeed.DigitalDeed__RecipientNotVerified.selector,
                unverifiedUser
            )
        );
        digitalDeed.transferFrom(verifiedUser, unverifiedUser, tokenId);
    }

    function test_Integration_MultipleUsersMultipleTokens() public {
        // Create multiple verified users
        address user1 = makeAddr("user1");
        address user2 = makeAddr("user2");
        address user3 = makeAddr("user3");

        allowlist.verifyAddress(user1);
        allowlist.verifyAddress(user2);
        allowlist.verifyAddress(user3);

        // Mint to different users
        uint256 token1 = digitalDeed.mint(user1, "ipfs://Qm1");
        uint256 token2 = digitalDeed.mint(user2, "ipfs://Qm2");
        uint256 token3 = digitalDeed.mint(user3, "ipfs://Qm3");

        // Verify ownership
        assertEq(digitalDeed.ownerOf(token1), user1);
        assertEq(digitalDeed.ownerOf(token2), user2);
        assertEq(digitalDeed.ownerOf(token3), user3);

        // Verify balances
        assertEq(digitalDeed.balanceOf(user1), 1);
        assertEq(digitalDeed.balanceOf(user2), 1);
        assertEq(digitalDeed.balanceOf(user3), 1);
    }

    /*//////////////////////////////////////////////////////////////
                        EDGE CASE TESTS
    //////////////////////////////////////////////////////////////*/

    function test_EdgeCase_MintingLargeNumberOfTokens() public {
        // Mint 100 tokens
        for (uint256 i = 0; i < 100; i++) {
            uint256 tokenId = digitalDeed.mint(verifiedUser, SAMPLE_URI);
            assertEq(tokenId, i);
        }

        assertEq(digitalDeed.balanceOf(verifiedUser), 100);
        assertEq(digitalDeed.getNextTokenId(), 100);
    }

    function test_EdgeCase_LongTokenURI() public {
        // Create very long URI
        string
            memory longURI = "ipfs://QmVeryLongHashThatGoesOnAndOnAndOnForAVeryLongTime1234567890abcdefghijklmnopqrstuvwxyz";

        uint256 tokenId = digitalDeed.mint(verifiedUser, longURI);
        assertEq(digitalDeed.tokenURI(tokenId), longURI);
    }

    /*//////////////////////////////////////////////////////////////
                        GAS REPORTING TESTS
    //////////////////////////////////////////////////////////////*/

    function test_Gas_MintCost() public {
        uint256 gasBefore = gasleft();
        digitalDeed.mint(verifiedUser, SAMPLE_URI);
        uint256 gasUsed = gasBefore - gasleft();

        console2.log("Gas used for mint:", gasUsed);
        // Typically around 150k-200k gas
    }

    function test_Gas_TransferCost() public {
        uint256 tokenId = digitalDeed.mint(verifiedUser, SAMPLE_URI);
        address verifiedReceiver = makeAddr("receiver");
        allowlist.verifyAddress(verifiedReceiver);

        vm.prank(verifiedUser);
        uint256 gasBefore = gasleft();
        digitalDeed.transferFrom(verifiedUser, verifiedReceiver, tokenId);
        uint256 gasUsed = gasBefore - gasleft();

        console2.log("Gas used for transfer:", gasUsed);
    }
}
