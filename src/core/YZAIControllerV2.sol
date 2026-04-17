// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "@openzeppelin/contracts/utils/Pausable.sol";
import "../interfaces/ISaleForge.sol";
import "../interfaces/ISaleForgeExtended.sol";
import "../interfaces/IRevenueSplitEngine.sol";

contract YZAIControllerV2 is ReentrancyGuard, Pausable {

    address public owner;
    ISaleForge public saleForge;
    address public treasuryVault;
    address public revenueSplitEngine;

    uint16 public constant TREASURY_BPS = 3000;
    uint16 public constant MAX_BPS = 10000;

    struct SaleInfo {
        string name;
        string symbol;
        address token;
        address creator;
        ISaleForge.SaleParams params;
    }

    mapping(address => bool) public approvedAgents;
    mapping(address => address) public saleToAgent;
    mapping(address => address[]) public agentSales;
    mapping(address => SaleInfo) public saleInfoByToken;
    mapping(bytes32 => address) public tokenByNameHash;

    address[] public allSales;

    event AgentApproved(address agent);
    event AgentRevoked(address agent);
    event SaleCreated(address token, address agent);
    event TreasuryVaultUpdated(address newVault);
    event OwnershipTransferred(address oldOwner, address newOwner);

    modifier onlyOwner() {
        require(msg.sender == owner, "Not owner");
        _;
    }

    modifier onlyApprovedAgent() {
        require(approvedAgents[msg.sender], "Not approved agent");
        _;
    }

    modifier onlySaleOwner(address token) {
        require(saleToAgent[token] != address(0), "Sale not found");
        require(
            saleToAgent[token] == msg.sender || msg.sender == owner,
            "Not sale owner"
        );
        _;
    }

    constructor(
        address _saleForge,
        address _revenueSplitEngine,
        address _treasuryVault
    ) {
        require(_saleForge != address(0), "Invalid saleForge");
        require(_revenueSplitEngine != address(0), "Invalid engine");
        require(_treasuryVault != address(0), "Invalid treasury");

        owner = msg.sender;

        saleForge = ISaleForge(_saleForge);
        revenueSplitEngine = _revenueSplitEngine;
        treasuryVault = _treasuryVault;
    }

    // =====================================================
    // ADMIN
    // =====================================================

    function transferOwnership(address newOwner)
        external
        onlyOwner
    {
        require(newOwner != address(0), "Invalid address");
        emit OwnershipTransferred(owner, newOwner);
        owner = newOwner;
    }

    function pause() external onlyOwner {
        _pause();
    }

    function unpause() external onlyOwner {
        _unpause();
    }

    function updateTreasuryVault(address newVault)
        external
        onlyOwner
    {
        require(newVault != address(0), "Invalid address");
        treasuryVault = newVault;
        emit TreasuryVaultUpdated(newVault);
    }

    function approveAgent(address agent)
        external
        onlyOwner
    {
        approvedAgents[agent] = true;
        emit AgentApproved(agent);
    }

    function revokeAgent(address agent)
        external
        onlyOwner
    {
        approvedAgents[agent] = false;
        emit AgentRevoked(agent);
    }

    // =====================================================
    // CREATE SALE
    // =====================================================

    function createSale(ISaleForge.SaleParams calldata params)
        external
        payable
        onlyApprovedAgent
        whenNotPaused
        nonReentrant
    {
        require(
            params.mktBps >= TREASURY_BPS,
            "mktBps must be >= 3000"
        );

        require(
            params.mktBps +
            params.deflationBps +
            params.dividendBps +
            params.lpBps == MAX_BPS,
            "Total BPS must equal 10000"
        );

        ISaleForge.SaleParams memory modifiedParams = params;
        modifiedParams.beneficiary = revenueSplitEngine;

        (address token,) =
            saleForge.createSale{value: msg.value}(modifiedParams);

        IRevenueSplitEngine(revenueSplitEngine).registerToken(
            token,
            msg.sender,
            params.mktBps
        );

        saleToAgent[token] = msg.sender;
        agentSales[msg.sender].push(token);
        allSales.push(token);

        saleInfoByToken[token] = SaleInfo({
            name: params.name,
            symbol: params.symbol,
            token: token,
            creator: msg.sender,
            params: modifiedParams
        });

        tokenByNameHash[
            keccak256(bytes(params.name))
        ] = token;

        emit SaleCreated(token, msg.sender);
    }

    function emergencyCancel(address token)
        external
        onlySaleOwner(token)
        nonReentrant
    {
        saleForge.cancelSale(token);
    }

    // =====================================================
    // WRAPPER WRITE FUNCTIONS
    // =====================================================

    function addToWhitelist(address token, address[] calldata users)
        external
        onlySaleOwner(token)
        whenNotPaused
    {
        ISaleForgeExtended(address(saleForge))
            .addToWhitelist(token, users);
    }

    function removeFromWhitelist(
        address token,
        address[] calldata users
    )
        external
        onlySaleOwner(token)
        whenNotPaused
    {
        ISaleForgeExtended(address(saleForge))
            .removeFromWhitelist(token, users);
    }

    function distributeTokens(address token, uint256 limit)
        external
        onlySaleOwner(token)
        whenNotPaused
        nonReentrant
        returns (uint256)
    {
        return
            ISaleForgeExtended(address(saleForge))
                .distributeTokens(token, limit);
    }

    function finalizeSaleAndDistribute(
        address token,
        uint256 limit
    )
        external
        onlySaleOwner(token)
        whenNotPaused
        nonReentrant
        returns (uint256)
    {
        return
            ISaleForgeExtended(address(saleForge))
                .finalizeSaleAndDistribute(token, limit);
    }

    // =====================================================
    // INVESTOR FUNCTIONS (PUBLIC)
    // =====================================================

    function claimTokens(address token)
        external
    {
        ISaleForgeExtended(address(saleForge))
            .claimTokens(token);
    }

    function getRefund(address token)
        external
    {
        ISaleForgeExtended(address(saleForge))
            .getRefund(token);
    }

    // =====================================================
    // READ WRAPPERS
    // =====================================================

    function getParticipantCount(address token)
        external
        view
        returns (uint256)
    {
        return
            ISaleForgeExtended(address(saleForge))
                .getParticipantCount(token);
    }

    function getParticipants(
        address token,
        uint256 offset,
        uint256 limit
    )
        external
        view
        returns (
            address[] memory participants,
            uint256[] memory amounts,
            uint256 totalCount
        )
    {
        return
            ISaleForgeExtended(address(saleForge))
                .getParticipants(token, offset, limit);
    }

    function getTokenDistributionProgress(address token)
        external
        view
        returns (
            uint256 distributed,
            uint256 total
        )
    {
        return
            ISaleForgeExtended(address(saleForge))
                .getTokenDistributionProgress(token);
    }

    // =====================================================
    // VIEW HELPERS
    // =====================================================

    function getAllSales()
        external
        view
        returns (address[] memory)
    {
        return allSales;
    }

    function getSaleCount()
        external
        view
        returns (uint256)
    {
        return allSales.length;
    }

    function getSaleInfo(address token)
        external
        view
        returns (SaleInfo memory)
    {
        return saleInfoByToken[token];
    }

    function findByName(string calldata name)
        external
        view
        returns (SaleInfo memory)
    {
        address token =
            tokenByNameHash[
                keccak256(bytes(name))
            ];

        require(token != address(0), "Not found");

        return saleInfoByToken[token];
    }

    function getAgentSales(address agent)
        external
        view
        returns (address[] memory)
    {
        return agentSales[agent];
    }
}