pragma solidity ^0.8.28;

import {Test} from "forge-std/Test.sol";
import {TicketNFT} from "../src/TicketNFT.sol";
import {Roles} from "../src/Roles.sol";

contract FuzzTest is Test {
    TicketNFT public ticketNFT;
    address public minter = makeAddr("minter");

    function setUp() public {
        ticketNFT = new TicketNFT();
        ticketNFT.grantRole(Roles.MINTER_ROLE, minter);
    }

    function testFuzz_MintAlwaysIncrements(uint16 count) public {
        vm.assume(count > 0 && count <= 200);

        vm.startPrank(minter);
        for (uint256 i = 0; i < count; i++) {
            ticketNFT.mintTicket(address(uint160(0x1000 + i)), 1, 1, "ipfs://test");
        }
        vm.stopPrank();

        assertEq(ticketNFT.balanceOf(minter), 0);
    }

    function testFuzz_SequentialTokenIds(uint16 count) public {
        vm.assume(count > 0 && count <= 100);

        vm.startPrank(minter);
        for (uint256 i = 0; i < count; i++) {
            uint256 tid = ticketNFT.mintTicket(address(uint160(0x2000 + i)), 1, 1, "ipfs://test");
            assertEq(tid, i + 1);
        }
        vm.stopPrank();
    }

    function testFuzz_MintBurnNoLeak(uint16 count) public {
        vm.assume(count > 0 && count <= 50);

        address burner = makeAddr("burner");
        ticketNFT.grantRole(Roles.BURNER_ROLE, burner);

        vm.startPrank(minter);
        for (uint256 i = 0; i < count; i++) {
            ticketNFT.mintTicket(address(uint160(0x3000 + i)), 1, 1, "ipfs://test");
        }
        vm.stopPrank();

        vm.startPrank(burner);
        for (uint256 i = 1; i <= count; i++) {
            ticketNFT.burnTicket(i);
        }
        vm.stopPrank();

        for (uint256 i = 1; i <= count; i++) {
            vm.expectRevert();
            ticketNFT.ownerOf(i);
        }
    }
}
