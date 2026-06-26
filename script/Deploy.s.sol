pragma solidity ^0.8.28;

import {Script} from "forge-std/Script.sol";
import {DeployBase} from "./DeployBase.s.sol";
import {IEntryPoint} from "@account-abstraction/interfaces/IEntryPoint.sol";

contract DeployScript is DeployBase {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("DEPLOYER_PRIVATE_KEY");
        address opsAddress = vm.envOr("OPS_ADDRESS", vm.addr(deployerPrivateKey));

        address entryPointAddress = vm.envOr(
            "ENTRYPOINT_ADDRESS",
            address(0x0000000071727De22E5E9d8BAf0edAc6f37da032)
        );

        deploy(deployerPrivateKey, entryPointAddress, opsAddress);
    }
}
