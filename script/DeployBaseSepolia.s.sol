pragma solidity ^0.8.28;

import {Script, console} from "forge-std/Script.sol";
import {DeployBase} from "./DeployBase.s.sol";
import {IEntryPoint} from "@account-abstraction/interfaces/IEntryPoint.sol";

contract DeployBaseSepoliaScript is DeployBase {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("DEPLOYER_PRIVATE_KEY");
        address opsAddress = vm.envOr("OPS_ADDRESS", vm.addr(deployerPrivateKey));

        address entryPointAddress = vm.envOr(
            "ENTRYPOINT_ADDRESS",
            address(0x0000000071727De22E5E9d8BAf0edAc6f37da032)
        );

        DeployedContracts memory deployed = deploy(deployerPrivateKey, entryPointAddress, opsAddress);

        console.log("");
        console.log("=== Verification Commands ===");
        console.log("Network: Base Sepolia (84532)");
        console.log("");
        console.log(string.concat(
            "forge verify-contract ",
            vm.toString(address(deployed.ticketNFT)),
            " src/TicketNFT.sol:TicketNFT --chain-id 84532 --watch"
        ));
        console.log(string.concat(
            "forge verify-contract ",
            vm.toString(address(deployed.paymaster)),
            " src/TicketPaymaster.sol:TicketPaymaster --chain-id 84532",
            " --constructor-args ",
            vm.toString(abi.encode(entryPointAddress, opsAddress, address(deployed.ticketNFT))),
            " --watch"
        ));
    }
}
