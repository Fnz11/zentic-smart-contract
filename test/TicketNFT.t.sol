pragma solidity ^0.8.28;

import {Test} from "forge-std/Test.sol";
import {TicketNFT} from "../src/TicketNFT.sol";
import {Roles} from "../src/Roles.sol";
import {ITicketNFT} from "../src/ITicketNFT.sol";
import {IERC721} from "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import {IAccessControl} from "@openzeppelin/contracts/access/IAccessControl.sol";

contract TicketNFTTest is Test {
    TicketNFT public ticketNFT;
    address public admin = makeAddr("admin");
    address public minter = makeAddr("minter");
    address public redeemer = makeAddr("redeemer");
    address public burner = makeAddr("burner");
    address public buyer = makeAddr("buyer");
    address public user = makeAddr("user");

    uint256 constant EVENT_ID = 1;
    uint256 constant CATEGORY_ID = 1;
    string constant METADATA_URI = "ipfs://test-metadata-uri";

    function setUp() public {
        vm.prank(admin);
        ticketNFT = new TicketNFT();
        vm.prank(admin);
        ticketNFT.grantRole(Roles.MINTER_ROLE, minter);
        vm.prank(admin);
        ticketNFT.grantRole(Roles.REDEEMER_ROLE, redeemer);
        vm.prank(admin);
        ticketNFT.grantRole(Roles.BURNER_ROLE, burner);
    }

    function _mint() internal returns (uint256) {
        vm.prank(minter);
        return ticketNFT.mintTicket(buyer, EVENT_ID, CATEGORY_ID, METADATA_URI);
    }

    function test_MintTicket() public {
        vm.expectEmit(true, true, true, true, address(ticketNFT));
        emit ITicketNFT.TicketMinted(1, EVENT_ID, CATEGORY_ID, buyer, block.timestamp);

        uint256 tokenId = _mint();

        assertEq(tokenId, 1);
        assertEq(ticketNFT.ownerOf(tokenId), buyer);
        assertEq(ticketNFT.tokenURI(tokenId), METADATA_URI);
    }

    function test_MintTicketIncrementsTokenId() public {
        vm.startPrank(minter);
        uint256 t1 = ticketNFT.mintTicket(buyer, EVENT_ID, CATEGORY_ID, METADATA_URI);
        uint256 t2 = ticketNFT.mintTicket(buyer, EVENT_ID, CATEGORY_ID, METADATA_URI);
        vm.stopPrank();

        assertEq(t1, 1);
        assertEq(t2, 2);
    }

    function test_RevertMintWithoutRole() public {
        vm.prank(user);
        vm.expectRevert(abi.encodeWithSelector(
            IAccessControl.AccessControlUnauthorizedAccount.selector,
            user,
            Roles.MINTER_ROLE
        ));
        ticketNFT.mintTicket(buyer, EVENT_ID, CATEGORY_ID, METADATA_URI);
    }

    function test_RedeemTicket() public {
        uint256 tokenId = _mint();

        vm.expectEmit(true, false, false, true, address(ticketNFT));
        emit ITicketNFT.TicketRedeemed(tokenId, block.timestamp);

        vm.prank(redeemer);
        ticketNFT.redeemTicket(tokenId);

        assertTrue(ticketNFT.isRedeemed(tokenId));
    }

    function test_RevertRedeemAlreadyRedeemed() public {
        uint256 tokenId = _mint();

        vm.prank(redeemer);
        ticketNFT.redeemTicket(tokenId);

        vm.prank(redeemer);
        vm.expectRevert(abi.encodeWithSelector(TicketNFT.TokenAlreadyRedeemed.selector, tokenId));
        ticketNFT.redeemTicket(tokenId);
    }

    function test_RevertRedeemNonExistentToken() public {
        vm.prank(redeemer);
        vm.expectRevert(abi.encodeWithSelector(TicketNFT.TokenDoesNotExist.selector, 999));
        ticketNFT.redeemTicket(999);
    }

    function test_RevertRedeemWithoutRole() public {
        uint256 tokenId = _mint();

        vm.prank(user);
        vm.expectRevert(abi.encodeWithSelector(
            IAccessControl.AccessControlUnauthorizedAccount.selector,
            user,
            Roles.REDEEMER_ROLE
        ));
        ticketNFT.redeemTicket(tokenId);
    }

    function test_BurnTicket() public {
        uint256 tokenId = _mint();

        vm.expectEmit(true, false, false, true, address(ticketNFT));
        emit ITicketNFT.TicketBurned(tokenId, block.timestamp);

        vm.prank(burner);
        ticketNFT.burnTicket(tokenId);

        vm.expectRevert();
        ticketNFT.ownerOf(tokenId);
    }

    function test_RevertBurnAlreadyRedeemed() public {
        uint256 tokenId = _mint();

        vm.prank(redeemer);
        ticketNFT.redeemTicket(tokenId);

        vm.prank(burner);
        vm.expectRevert(abi.encodeWithSelector(TicketNFT.CannotBurnRedeemedTicket.selector, tokenId));
        ticketNFT.burnTicket(tokenId);
    }

    function test_RevertBurnNonexistentToken() public {
        vm.prank(burner);
        vm.expectRevert(abi.encodeWithSelector(TicketNFT.TokenDoesNotExist.selector, 999));
        ticketNFT.burnTicket(999);
    }

    function test_RevertBurnWithoutRole() public {
        uint256 tokenId = _mint();

        vm.prank(user);
        vm.expectRevert(abi.encodeWithSelector(
            IAccessControl.AccessControlUnauthorizedAccount.selector,
            user,
            Roles.BURNER_ROLE
        ));
        ticketNFT.burnTicket(tokenId);
    }

    function test_RevertIsRedeemedNonExistent() public {
        vm.expectRevert(abi.encodeWithSelector(TicketNFT.TokenDoesNotExist.selector, 999));
        ticketNFT.isRedeemed(999);
    }

    function test_TransferTicket() public {
        uint256 tokenId = _mint();
        address recipient = makeAddr("recipient");

        vm.prank(buyer);
        ticketNFT.transferFrom(buyer, recipient, tokenId);

        assertEq(ticketNFT.ownerOf(tokenId), recipient);
    }

    function test_RevertMintToContractWithoutReceiver() public {
        address nonReceiver = address(new NoReceiveContract());

        vm.prank(minter);
        vm.expectRevert(abi.encodeWithSelector(
            bytes4(keccak256("ERC721InvalidReceiver(address)")),
            nonReceiver
        ));
        ticketNFT.mintTicket(nonReceiver, EVENT_ID, CATEGORY_ID, METADATA_URI);
    }

    function test_TokenURIMatches() public {
        uint256 tokenId = _mint();
        assertEq(ticketNFT.tokenURI(tokenId), METADATA_URI);
    }

    function test_SupportsInterfaces() public {
        assertTrue(ticketNFT.supportsInterface(type(IERC721).interfaceId));
        assertTrue(ticketNFT.supportsInterface(type(ITicketNFT).interfaceId));
        assertTrue(ticketNFT.supportsInterface(0x49064906));
    }

    function test_AdminCanRevokeRole() public {
        vm.prank(admin);
        ticketNFT.revokeRole(Roles.MINTER_ROLE, minter);

        vm.prank(minter);
        vm.expectRevert(abi.encodeWithSelector(
            IAccessControl.AccessControlUnauthorizedAccount.selector,
            minter,
            Roles.MINTER_ROLE
        ));
        ticketNFT.mintTicket(buyer, EVENT_ID, CATEGORY_ID, METADATA_URI);
    }

    function test_AdminCanGrantRole() public {
        address newMinter = makeAddr("newMinter");

        vm.prank(admin);
        ticketNFT.grantRole(Roles.MINTER_ROLE, newMinter);

        vm.prank(newMinter);
        uint256 tokenId = ticketNFT.mintTicket(buyer, EVENT_ID, CATEGORY_ID, METADATA_URI);
        assertEq(tokenId, 1);
    }

    function test_DoubleBurnReverts() public {
        uint256 tokenId = _mint();

        vm.prank(burner);
        ticketNFT.burnTicket(tokenId);

        vm.prank(burner);
        vm.expectRevert(abi.encodeWithSelector(TicketNFT.TokenDoesNotExist.selector, tokenId));
        ticketNFT.burnTicket(tokenId);
    }

    function test_MintTicketWithEmptyURI() public {
        vm.prank(minter);
        ticketNFT.mintTicket(buyer, EVENT_ID, CATEGORY_ID, "");

        assertEq(ticketNFT.tokenURI(1), "");
    }

    function test_MintMultipleEvents() public {
        vm.startPrank(minter);
        uint256 t1 = ticketNFT.mintTicket(buyer, 10, CATEGORY_ID, METADATA_URI);
        uint256 t2 = ticketNFT.mintTicket(buyer, 20, CATEGORY_ID, METADATA_URI);
        vm.stopPrank();

        assertEq(t1, 1);
        assertEq(t2, 2);
    }

    function test_MintAndBurnMultiple() public {
        vm.startPrank(minter);
        for (uint256 i = 0; i < 5; i++) {
            ticketNFT.mintTicket(buyer, EVENT_ID, CATEGORY_ID, METADATA_URI);
        }
        vm.stopPrank();

        vm.startPrank(burner);
        for (uint256 i = 1; i <= 5; i++) {
            ticketNFT.burnTicket(i);
        }
        vm.stopPrank();

        for (uint256 i = 1; i <= 5; i++) {
            vm.expectRevert(abi.encodeWithSelector(TicketNFT.TokenDoesNotExist.selector, i));
            ticketNFT.isRedeemed(i);
        }
    }

    function test_RevertRedeemAfterBurn() public {
        uint256 tokenId = _mint();

        vm.prank(burner);
        ticketNFT.burnTicket(tokenId);

        vm.prank(redeemer);
        vm.expectRevert(abi.encodeWithSelector(TicketNFT.TokenDoesNotExist.selector, tokenId));
        ticketNFT.redeemTicket(tokenId);
    }

    function test_RedeemAfterTransfer() public {
        uint256 tokenId = _mint();
        address recipient = makeAddr("recipient");

        vm.prank(buyer);
        ticketNFT.transferFrom(buyer, recipient, tokenId);

        vm.prank(redeemer);
        ticketNFT.redeemTicket(tokenId);

        assertTrue(ticketNFT.isRedeemed(tokenId));
    }
}

contract NoReceiveContract {
}
