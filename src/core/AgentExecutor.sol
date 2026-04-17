// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "../core/TreasuryVault.sol";

contract AgentExecutor {

    address public owner;
    TreasuryVault public treasury;

    modifier onlyOwner() {
        require(msg.sender == owner, "Not owner");
        _;
    }

    constructor(address payable _treasury) {
        owner = msg.sender;
        treasury = TreasuryVault(_treasury);
    }

    function executeBuyback(address to, uint256 amount)
        external
        onlyOwner
    {
        treasury.useBuybackReserve(to, amount);
    }

    function rewardAgent(address agent, uint256 amount)
        external
        onlyOwner
    {
        treasury.rewardAgent(agent, amount);
    }
}