// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract TreasuryVaultV2 is ReentrancyGuard {

    address public owner;
    address public executor;
    address public actualTreasuryWallet;

    uint256 public buybackReserve;
    uint256 public agentRewardPool;

    address public revenueEngine;

    uint256 public constant BUYBACK_PERCENT = 20;
    uint256 public constant AGENT_PERCENT = 30;
    uint256 public constant TREASURY_PERCENT = 50;

    event ProfitReceived(uint256 amount);
    event ProfitDistributed(
        uint256 total,
        uint256 buybackAmount,
        uint256 agentAmount,
        uint256 treasuryAmount
    );
    event ExecutorUpdated(address newExecutor);
    event TreasuryWalletUpdated(address newWallet);
    event OwnershipTransferred(address oldOwner, address newOwner);

    uint256 public emergencyUnlockTime;
    uint256 public constant EMERGENCY_DELAY = 2 days;

    event EmergencyUnlockScheduled(uint256 unlockTime);
    event EmergencyWithdrawExecuted(address indexed to, uint256 amount);

    event EmergencyWithdraw(uint256 amount);

    modifier onlyOwner() {
        require(msg.sender == owner, "Not owner");
        _;
    }

    modifier onlyExecutor() {
        require(msg.sender == executor, "Not executor");
        _;
    }

    modifier onlyRevenueEngine() {
        require(msg.sender == revenueEngine, "Not engine");
        _;
    }

    modifier emergencyReady() {
        require(
            emergencyUnlockTime != 0 &&
            block.timestamp >= emergencyUnlockTime,
            "Emergency not unlocked"
        );
        _;
    }

    constructor(address _actualTreasuryWallet) {
        require(_actualTreasuryWallet != address(0), "Invalid treasury wallet");

        owner = msg.sender;
        actualTreasuryWallet = _actualTreasuryWallet;
    }

    // =====================================================
    // RECEIVE AUTO SPLIT
    // =====================================================

    receive() external payable nonReentrant {
        require(msg.value > 0, "No value sent");

        emit ProfitReceived(msg.value);

        _split(msg.value);
    }

    // =====================================================
    // INTERNAL SPLIT LOGIC
    // =====================================================

    function _split(uint256 amount) internal {

        uint256 buybackAmount = (amount * BUYBACK_PERCENT) / 100;
        uint256 agentAmount = (amount * AGENT_PERCENT) / 100;
        uint256 treasuryAmount =
            amount - buybackAmount - agentAmount;

        buybackReserve += buybackAmount;
        agentRewardPool += agentAmount;

        payable(actualTreasuryWallet).transfer(treasuryAmount);

        emit ProfitDistributed(
            amount,
            buybackAmount,
            agentAmount,
            treasuryAmount
        );
    }

    // =====================================================
    // EXECUTOR FUNCTIONS
    // =====================================================

    function useBuybackReserve(address to, uint256 amount)
        external
        onlyExecutor
        nonReentrant
    {
        require(amount > 0, "Invalid amount");
        require(buybackReserve >= amount, "Insufficient reserve");

        buybackReserve -= amount;

        payable(to).transfer(amount);
    }

    function rewardAgent(address agent, uint256 amount)
        external
        onlyExecutor
        nonReentrant
    {
        require(amount > 0, "Invalid amount");
        require(agentRewardPool >= amount, "Insufficient pool");

        agentRewardPool -= amount;

        payable(agent).transfer(amount);
    }

    function setRevenueEngine(address _engine)
        external
        onlyOwner
    {
        require(_engine != address(0), "Invalid engine");
        revenueEngine = _engine;
    }

    // =====================================================
    // ADMIN FUNCTIONS
    // =====================================================

    function setExecutor(address newExecutor)
        external
        onlyOwner
    {
        require(newExecutor != address(0), "Invalid executor");
        executor = newExecutor;
        emit ExecutorUpdated(newExecutor);
    }

    function updateActualTreasuryWallet(address newWallet)
        external
        onlyOwner
    {
        require(newWallet != address(0), "Invalid address");
        actualTreasuryWallet = newWallet;
        emit TreasuryWalletUpdated(newWallet);
    }

    function transferOwnership(address newOwner)
        external
        onlyOwner
    {
        require(newOwner != address(0), "Invalid address");
        emit OwnershipTransferred(owner, newOwner);
        owner = newOwner;
    }

    function unlockEmergency()
        external
        onlyOwner
    {
        emergencyUnlockTime = block.timestamp + EMERGENCY_DELAY;

        emit EmergencyUnlockScheduled(emergencyUnlockTime);
    }

    function emergencyWithdrawAll()
        external
        onlyOwner
        emergencyReady
    {
        uint256 amount = address(this).balance;
        require(amount > 0, "No balance");

        emergencyUnlockTime = 0; // reset lock

        payable(actualTreasuryWallet).transfer(amount);

        emit EmergencyWithdrawExecuted(
            actualTreasuryWallet,
            amount
        );
    }

    // =====================================================
    // VIEW FUNCTIONS
    // =====================================================

    function getReserves()
        external
        view
        returns (uint256 buyback, uint256 agentPool)
    {
        return (buybackReserve, agentRewardPool);
    }
}