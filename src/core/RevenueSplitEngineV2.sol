// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";


contract RevenueSplitEngineV2 is ReentrancyGuard {

    address public owner;
    address public saleForge;
    address public treasuryVault;

    uint16 public constant TREASURY_BPS = 3000;
    uint16 public constant MAX_BPS = 10000;

    struct TokenConfig {
        address creator;
        uint16 mktBps;
        bool registered;
    }

    mapping(address => TokenConfig) public tokenConfig;

    event TokenRegistered(address token, address creator, uint16 mktBps);
    event PresaleRevenueForwarded(uint256 amount);
    event TradingTaxDistributed(
        address token,
        uint256 total,
        uint256 treasuryShare,
        uint256 creatorShare
    );
    event SaleForgeUpdated(address newSaleForge);
    event TreasuryVaultUpdated(address newVault);
    event OwnershipTransferred(address oldOwner, address newOwner);
    event EmergencyWithdraw(uint256 amount);

    address public controller;

    modifier onlyOwner() {
        require(msg.sender == owner, "Not owner");
        _;
    }

    modifier onlySaleForge() {
        require(msg.sender == saleForge, "Not SaleForge");
        _;
    }

    modifier onlyController() {
        require(msg.sender == controller, "Not controller");
        _;
    }

    constructor(
        address _saleForge,
        address _treasuryVault
    ) {
        require(_saleForge != address(0), "Invalid SaleForge");
        require(_treasuryVault != address(0), "Invalid TreasuryVault");

        owner = msg.sender;
        saleForge = _saleForge;
        treasuryVault = _treasuryVault;
    }

    // =====================================================
    // RECEIVE ROUTING
    // =====================================================

    receive() external payable nonReentrant {
        require(msg.value > 0, "No value sent");

        if (msg.sender == saleForge) {
            _handlePresale(msg.value);
        } else if (tokenConfig[msg.sender].registered) {
            _handleTradingTax(msg.sender, msg.value);
        } else {
            revert("Unknown sender");
        }
    }

    // =====================================================
    // PRESALE ROUTING
    // =====================================================

    function _handlePresale(uint256 amount) internal {
        payable(treasuryVault).transfer(amount);
        emit PresaleRevenueForwarded(amount);
    }

    // =====================================================
    // TRADING TAX ROUTING
    // =====================================================

    function _handleTradingTax(address token, uint256 amount) internal {

        TokenConfig memory config = tokenConfig[token];

        uint256 treasuryShare =
            (amount * TREASURY_BPS) / config.mktBps;

        uint256 creatorShare =
            amount - treasuryShare;

        payable(treasuryVault).transfer(treasuryShare);

        if (creatorShare > 0) {
            payable(config.creator).transfer(creatorShare);
        }

        emit TradingTaxDistributed(
            token,
            amount,
            treasuryShare,
            creatorShare
        );
    }

    // =====================================================
    // TOKEN REGISTRATION
    // =====================================================

    function registerToken(
        address token,
        address creator,
        uint16 mktBps
    )
        external
        onlyController
    {
        require(token != address(0), "Invalid token");
        require(creator != address(0), "Invalid creator");
        require(mktBps >= TREASURY_BPS, "mktBps below minimum");
        require(mktBps <= MAX_BPS, "Invalid mktBps");

        tokenConfig[token] = TokenConfig({
            creator: creator,
            mktBps: mktBps,
            registered: true
        });

        emit TokenRegistered(token, creator, mktBps);
    }

    // =====================================================
    // ADMIN
    // =====================================================

    function setController(address _controller)
        external
        onlyOwner
    {
        require(_controller != address(0), "Invalid address");
        controller = _controller;
    }

    function updateSaleForge(address newSaleForge)
        external
        onlyOwner
    {
        require(newSaleForge != address(0), "Invalid address");
        saleForge = newSaleForge;
        emit SaleForgeUpdated(newSaleForge);
    }

    function updateTreasuryVault(address newVault)
        external
        onlyOwner
    {
        require(newVault != address(0), "Invalid address");
        treasuryVault = newVault;
        emit TreasuryVaultUpdated(newVault);
    }

    function transferOwnership(address newOwner)
        external
        onlyOwner
    {
        require(newOwner != address(0), "Invalid address");
        emit OwnershipTransferred(owner, newOwner);
        owner = newOwner;
    }

    function emergencyWithdrawAll()
        external
        onlyOwner
    {
        uint256 amount = address(this).balance;
        require(amount > 0, "No balance");

        payable(treasuryVault).transfer(amount);

        emit EmergencyWithdraw(amount);
    }

    // =====================================================
    // SIMULATION (READ ONLY)
    // =====================================================

    function simulateTradingTaxSplit(
        address token,
        uint256 amount
    )
        external
        view
        returns (
            uint256 treasuryShare,
            uint256 creatorShare
        )
    {
        require(tokenConfig[token].registered, "Token not registered");
        require(amount > 0, "Invalid amount");

        uint16 mktBps = tokenConfig[token].mktBps;

        treasuryShare = (amount * TREASURY_BPS) / mktBps;
        creatorShare = amount - treasuryShare;
    }

    function simulatePresaleSplit(uint256 amount)
        external
        pure
        returns (
            uint256 toBuyback,
            uint256 toAgentPool,
            uint256 toProjectTreasury
        )
    {
        require(amount > 0, "Invalid amount");

        toBuyback = (amount * 20) / 100;
        toAgentPool = (amount * 30) / 100;
        toProjectTreasury = amount - toBuyback - toAgentPool;
    }

    function getSplitPreview(
        uint16 mktBps,
        uint256 amount
    )
        external
        pure
        returns (
            uint256 treasuryShare,
            uint256 creatorShare
        )
    {
        require(mktBps >= TREASURY_BPS, "mktBps below minimum");
        require(mktBps <= MAX_BPS, "Invalid mktBps");
        require(amount > 0, "Invalid amount");

        treasuryShare = (amount * TREASURY_BPS) / mktBps;
        creatorShare = amount - treasuryShare;
    }
}