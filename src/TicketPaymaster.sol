// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import {BasePaymaster} from "@account-abstraction/core/BasePaymaster.sol";
import {PackedUserOperation} from "@account-abstraction/interfaces/PackedUserOperation.sol";
import {IEntryPoint} from "@account-abstraction/interfaces/IEntryPoint.sol";
import {ITicketNFT} from "./ITicketNFT.sol";

/// @notice ERC-4337 Paymaster that sponsors gas for TicketNFT operations.
/// @dev Validates UserOps by decoding SimpleAccount's execute(address,uint256,bytes)
///      from callData, extracting the inner function selector. Only allows mintTicket,
///      redeemTicket, and burnTicket calls to the TicketNFT contract.
///      Assumes the account uses SimpleAccount's execute(address,uint256,bytes) pattern.
///      Does NOT support executeBatch or custom dispatch. If a different account
///      contract is used, the callData layout must match SimpleAccount's encoding.
contract TicketPaymaster is BasePaymaster {
    error InvalidTarget(address target);
    error SelectorNotAllowed(bytes4 selector);
    error GasCostExceedsLimit(uint256 cost, uint256 limit);
    error InvalidCallDataLength(uint256 length);

    ITicketNFT public ticketNFT;
    mapping(bytes4 => bool) public allowedSelectors;
    uint256 public maxGasCost;

    event SelectorToggled(bytes4 indexed selector, bool allowed);
    event MaxGasCostUpdated(uint256 oldMaxCost, uint256 newMaxCost);

    constructor(IEntryPoint _entryPoint, address _owner, ITicketNFT _ticketNFT) BasePaymaster(_entryPoint, _owner) {
        ticketNFT = _ticketNFT;
        allowedSelectors[ITicketNFT.mintTicket.selector] = true;
        allowedSelectors[ITicketNFT.redeemTicket.selector] = true;
        allowedSelectors[ITicketNFT.burnTicket.selector] = true;
        maxGasCost = 0.01 ether;
    }

    function _validateEntryPointInterface(IEntryPoint ep) internal view virtual override {
        require(address(ep) != address(0), "EntryPoint cannot be zero");
    }

    function setAllowedSelector(bytes4 selector, bool allowed) external onlyOwner {
        allowedSelectors[selector] = allowed;
        emit SelectorToggled(selector, allowed);
    }

    function setMaxGasCost(uint256 _maxGasCost) external onlyOwner {
        emit MaxGasCostUpdated(maxGasCost, _maxGasCost);
        maxGasCost = _maxGasCost;
    }

    function _validatePaymasterUserOp(PackedUserOperation calldata userOp, bytes32, uint256 maxCost) internal virtual override returns (bytes memory context, uint256 validationData) {
        bytes calldata callData = userOp.callData;
        if (callData.length < 136) revert InvalidCallDataLength(callData.length);

        address target;
        bytes4 innerSelector;
        assembly {
            target := calldataload(add(callData.offset, 4))
            let funcRelOffset := calldataload(add(callData.offset, 68))
            let funcAbsStart := add(add(callData.offset, 4), funcRelOffset)
            innerSelector := shr(224, calldataload(add(funcAbsStart, 32)))
        }

        if (target != address(ticketNFT)) revert InvalidTarget(target);
        if (!allowedSelectors[innerSelector]) revert SelectorNotAllowed(innerSelector);
        if (maxCost > maxGasCost) revert GasCostExceedsLimit(maxCost, maxGasCost);

        context = "";
        validationData = 0;
    }
}
