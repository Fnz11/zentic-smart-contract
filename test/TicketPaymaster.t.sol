pragma solidity ^0.8.28;

import {Test} from "forge-std/Test.sol";
import {TicketNFT} from "../src/TicketNFT.sol";
import {Roles} from "../src/Roles.sol";
import {ITicketNFT} from "../src/ITicketNFT.sol";
import {TicketPaymaster} from "../src/TicketPaymaster.sol";
import {PackedUserOperation} from "@account-abstraction/interfaces/PackedUserOperation.sol";
import {IEntryPoint} from "@account-abstraction/interfaces/IEntryPoint.sol";
import {IERC165} from "@openzeppelin/contracts/utils/introspection/IERC165.sol";

bytes4 constant EXECUTE_SELECTOR = bytes4(keccak256("execute(address,uint256,bytes)"));
address constant MOCK_ENTRY = address(0xBEEF);

contract TicketPaymasterTest is Test {
    TicketNFT public ticketNFT;
    TicketPaymaster public paymaster;
    address public owner = makeAddr("owner");

    uint256 constant EVENT_ID = 1;
    uint256 constant CATEGORY_ID = 1;
    string constant METADATA_URI = "ipfs://test";

    function setUp() public {
        vm.mockCall(
            MOCK_ENTRY,
            abi.encodeWithSelector(IERC165.supportsInterface.selector, type(IEntryPoint).interfaceId),
            abi.encode(true)
        );
        vm.prank(owner);
        ticketNFT = new TicketNFT();
        vm.prank(owner);
        ticketNFT.grantRole(Roles.MINTER_ROLE, owner);

        vm.prank(owner);
        paymaster = new TicketPaymaster(IEntryPoint(MOCK_ENTRY), owner, ITicketNFT(address(ticketNFT)));
    }

    function _buildExecuteCallData(address target, bytes memory innerCalldata) internal pure returns (bytes memory) {
        return abi.encodeWithSelector(EXECUTE_SELECTOR, target, uint256(0), innerCalldata);
    }

    function _buildMintUserOp() internal view returns (PackedUserOperation memory) {
        bytes memory inner = abi.encodeWithSelector(ITicketNFT.mintTicket.selector, address(0x1111), EVENT_ID, CATEGORY_ID, METADATA_URI);
        bytes memory execute = _buildExecuteCallData(address(ticketNFT), inner);

        return PackedUserOperation({
            sender: address(0xCAFE),
            nonce: 0,
            initCode: "",
            callData: execute,
            accountGasLimits: bytes32(uint256(1e6)),
            preVerificationGas: 50000,
            gasFees: bytes32(uint256(1 gwei)),
            paymasterAndData: "",
            signature: ""
        });
    }

    function test_ConstructorStoresTicketNFT() public {
        assertEq(address(paymaster.ticketNFT()), address(ticketNFT));
    }

    function test_AllowedSelectorsPreconfigured() public {
        assertTrue(paymaster.allowedSelectors(ITicketNFT.mintTicket.selector));
        assertTrue(paymaster.allowedSelectors(ITicketNFT.redeemTicket.selector));
        assertTrue(paymaster.allowedSelectors(ITicketNFT.burnTicket.selector));
    }

    function test_ConstructorSetsDefaultMaxGasCost() public {
        assertEq(paymaster.maxGasCost(), 0.01 ether);
    }

    function test_OwnerCanSetAllowedSelector() public {
        bytes4 sel = bytes4(keccak256("someFn()"));

        vm.prank(owner);
        vm.expectEmit(true, true, true, true, address(paymaster));
        emit TicketPaymaster.SelectorToggled(sel, true);
        paymaster.setAllowedSelector(sel, true);

        assertTrue(paymaster.allowedSelectors(sel));

        vm.prank(owner);
        paymaster.setAllowedSelector(sel, false);
        assertFalse(paymaster.allowedSelectors(sel));
    }

    function test_NonOwnerCannotSetSelector() public {
        bytes4 sel = bytes4(keccak256("someFn()"));
        address user = makeAddr("user");

        vm.prank(user);
        vm.expectRevert();
        paymaster.setAllowedSelector(sel, true);
    }

    function test_OwnerCanSetMaxGasCost() public {
        vm.prank(owner);
        vm.expectEmit(true, true, true, true, address(paymaster));
        emit TicketPaymaster.MaxGasCostUpdated(0.01 ether, 1 ether);
        paymaster.setMaxGasCost(1 ether);

        assertEq(paymaster.maxGasCost(), 1 ether);
    }

    function test_ValidMintUserOpPasses() public {
        PackedUserOperation memory userOp = _buildMintUserOp();

        vm.prank(MOCK_ENTRY);
        (bytes memory context, uint256 validationData) = paymaster.validatePaymasterUserOp(userOp, keccak256("test"), 0.001 ether);

        assertEq(context, "");
        assertEq(validationData, 0);
    }

    function test_ValidRedeemUserOpPasses() public {
        vm.prank(owner);
        uint256 tokenId = ticketNFT.mintTicket(address(0x1111), EVENT_ID, CATEGORY_ID, METADATA_URI);

        bytes memory inner = abi.encodeWithSelector(ITicketNFT.redeemTicket.selector, tokenId);
        bytes memory execute = _buildExecuteCallData(address(ticketNFT), inner);

        PackedUserOperation memory userOp = PackedUserOperation({
            sender: address(0xCAFE),
            nonce: 0,
            initCode: "",
            callData: execute,
            accountGasLimits: bytes32(uint256(1e6)),
            preVerificationGas: 50000,
            gasFees: bytes32(uint256(1 gwei)),
            paymasterAndData: "",
            signature: ""
        });

        vm.prank(MOCK_ENTRY);
        (bytes memory context, uint256 validationData) = paymaster.validatePaymasterUserOp(userOp, keccak256("test"), 0.001 ether);

        assertEq(context, "");
        assertEq(validationData, 0);
    }

    function test_ValidBurnUserOpPasses() public {
        vm.prank(owner);
        uint256 tokenId = ticketNFT.mintTicket(address(0x1111), EVENT_ID, CATEGORY_ID, METADATA_URI);

        bytes memory inner = abi.encodeWithSelector(ITicketNFT.burnTicket.selector, tokenId);
        bytes memory execute = _buildExecuteCallData(address(ticketNFT), inner);

        PackedUserOperation memory userOp = PackedUserOperation({
            sender: address(0xCAFE),
            nonce: 0,
            initCode: "",
            callData: execute,
            accountGasLimits: bytes32(uint256(1e6)),
            preVerificationGas: 50000,
            gasFees: bytes32(uint256(1 gwei)),
            paymasterAndData: "",
            signature: ""
        });

        vm.prank(MOCK_ENTRY);
        (bytes memory context, uint256 validationData) = paymaster.validatePaymasterUserOp(userOp, keccak256("test"), 0.001 ether);

        assertEq(context, "");
        assertEq(validationData, 0);
    }

    function test_RevertIfTargetIsNotTicketNFT() public {
        bytes memory inner = abi.encodeWithSelector(ITicketNFT.mintTicket.selector, address(0x1111), EVENT_ID, CATEGORY_ID, METADATA_URI);
        bytes memory execute = _buildExecuteCallData(address(0xDEAD), inner);

        PackedUserOperation memory userOp = PackedUserOperation({
            sender: address(0xCAFE),
            nonce: 0,
            initCode: "",
            callData: execute,
            accountGasLimits: bytes32(uint256(1e6)),
            preVerificationGas: 50000,
            gasFees: bytes32(uint256(1 gwei)),
            paymasterAndData: "",
            signature: ""
        });

        vm.prank(MOCK_ENTRY);
        vm.expectRevert(abi.encodeWithSelector(TicketPaymaster.InvalidTarget.selector, address(0xDEAD)));
        paymaster.validatePaymasterUserOp(userOp, keccak256("test"), 0.001 ether);
    }

    function test_RevertIfSelectorNotAllowed() public {
        bytes memory inner = abi.encodeWithSelector(bytes4(keccak256("randomFn()")));
        bytes memory execute = _buildExecuteCallData(address(ticketNFT), inner);

        PackedUserOperation memory userOp = PackedUserOperation({
            sender: address(0xCAFE),
            nonce: 0,
            initCode: "",
            callData: execute,
            accountGasLimits: bytes32(uint256(1e6)),
            preVerificationGas: 50000,
            gasFees: bytes32(uint256(1 gwei)),
            paymasterAndData: "",
            signature: ""
        });

        vm.prank(MOCK_ENTRY);
        vm.expectRevert(abi.encodeWithSelector(TicketPaymaster.SelectorNotAllowed.selector, bytes4(keccak256("randomFn()"))));
        paymaster.validatePaymasterUserOp(userOp, keccak256("test"), 0.001 ether);
    }

    function test_RevertIfGasCostExceedsMax() public {
        PackedUserOperation memory userOp = _buildMintUserOp();

        vm.prank(MOCK_ENTRY);
        vm.expectRevert(abi.encodeWithSelector(TicketPaymaster.GasCostExceedsLimit.selector, 2 ether, 0.01 ether));
        paymaster.validatePaymasterUserOp(userOp, keccak256("test"), 2 ether);
    }

    function test_EmptyCallDataStillProcesses() public {
        PackedUserOperation memory userOp = PackedUserOperation({
            sender: address(0xCAFE),
            nonce: 0,
            initCode: "",
            callData: abi.encodeWithSelector(EXECUTE_SELECTOR, address(ticketNFT), uint256(0), ""),
            accountGasLimits: bytes32(uint256(1e6)),
            preVerificationGas: 50000,
            gasFees: bytes32(uint256(1 gwei)),
            paymasterAndData: "",
            signature: ""
        });

        vm.prank(MOCK_ENTRY);
        vm.expectRevert(abi.encodeWithSelector(TicketPaymaster.SelectorNotAllowed.selector, bytes4(0)));
        paymaster.validatePaymasterUserOp(userOp, keccak256("test"), 0.001 ether);
    }

    function test_NonOwnerCannotSetMaxGasCost() public {
        address user = makeAddr("user");
        vm.prank(user);
        vm.expectRevert();
        paymaster.setMaxGasCost(1 ether);
    }
}
