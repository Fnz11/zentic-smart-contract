pragma solidity ^0.8.28;

import {Script, console} from "forge-std/Script.sol";
import {TicketNFT} from "../src/TicketNFT.sol";
import {TicketPaymaster} from "../src/TicketPaymaster.sol";
import {IEntryPoint} from "@account-abstraction/interfaces/IEntryPoint.sol";
import {Roles} from "../src/Roles.sol";
import {ITicketNFT} from "../src/ITicketNFT.sol";

contract DeployBase is Script {
    struct DeployedContracts {
        TicketNFT ticketNFT;
        TicketPaymaster paymaster;
    }

    function deploy(uint256 deployerPrivateKey, address entryPointAddress, address opsAddress) internal returns (DeployedContracts memory) {
        address deployerAddress = vm.addr(deployerPrivateKey);

        vm.startBroadcast(deployerPrivateKey);

        TicketNFT ticketNFT = new TicketNFT();
        IEntryPoint entryPoint = IEntryPoint(entryPointAddress);
        TicketPaymaster paymaster = new TicketPaymaster(entryPoint, deployerAddress, ITicketNFT(address(ticketNFT)));

        ticketNFT.grantRole(Roles.MINTER_ROLE, opsAddress);
        ticketNFT.grantRole(Roles.REDEEMER_ROLE, opsAddress);
        ticketNFT.grantRole(Roles.BURNER_ROLE, opsAddress);

        if (opsAddress != deployerAddress) {
            ticketNFT.renounceRole(Roles.MINTER_ROLE, deployerAddress);
            ticketNFT.renounceRole(Roles.REDEEMER_ROLE, deployerAddress);
            ticketNFT.renounceRole(Roles.BURNER_ROLE, deployerAddress);
            ticketNFT.renounceRole(ticketNFT.DEFAULT_ADMIN_ROLE(), deployerAddress);
            console.log("WARNING: DEFAULT_ADMIN_ROLE renounced. No one can grant new roles.");
            console.log("If opsAddress key is lost, contract is permanently locked.");
        }

        vm.stopBroadcast();

        console.log("TicketNFT deployed at:", address(ticketNFT));
        console.log("TicketPaymaster deployed at:", address(paymaster));
        console.log("EntryPoint:", address(entryPoint));
        console.log("Deployer:", deployerAddress);
        console.log("Ops address (MINTER/REDEEMER/BURNER):", opsAddress);

        return DeployedContracts({ticketNFT: ticketNFT, paymaster: paymaster});
    }
}
