// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";

import "../src/core/TreasuryVaultV2.sol";
import "../src/core/RevenueSplitEngineV2.sol";
import "../src/core/YZAIControllerV2.sol";
import "../src/core/AgentExecutor.sol";

contract DeployYZAI is Script {

    function run() external {

        vm.startBroadcast();

        // =====================================================
        // CONFIGURATION
        // =====================================================

        address saleForgeAddress = 0x698c3dfA8D2715337822cDD542c95B0d434314cc;
        address actualTreasuryWallet = 0xb76E58875779E4aC63a6Ff68F6c5a3dea7c9dFa1;

        // =====================================================
        // DEPLOY TREASURY VAULT
        // =====================================================

        TreasuryVaultV2 treasury =
            new TreasuryVaultV2(actualTreasuryWallet);

        // =====================================================
        // DEPLOY REVENUE SPLIT ENGINE
        // =====================================================

        RevenueSplitEngineV2 revenueEngine =
            new RevenueSplitEngineV2(
                saleForgeAddress,
                address(treasury)
            );

        // =====================================================
        // DEPLOY EXECUTOR
        // =====================================================

        AgentExecutor executor =
            new AgentExecutor(payable(address(treasury)));

        treasury.setExecutor(address(executor));

        // =====================================================
        // DEPLOY CONTROLLER
        // =====================================================

        YZAIControllerV2 controller =
            new YZAIControllerV2(
                saleForgeAddress,
                address(revenueEngine),
                address(treasury)
            );

        // =====================================================
        // CONNECT COMPONENTS
        // =====================================================

        treasury.setRevenueEngine(address(revenueEngine));
        revenueEngine.setController(address(controller));

        revenueEngine.transferOwnership(msg.sender);
        controller.transferOwnership(msg.sender);

        vm.stopBroadcast();

        console.log("TreasuryVault:", address(treasury));
        console.log("AgentExecutor:", address(executor));
        console.log("RevenueSplitEngine:", address(revenueEngine));
        console.log("YZAIController:", address(controller));
    }
}