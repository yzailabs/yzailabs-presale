// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface ISaleForgeExtended {

    // ================================
    // WHITELIST
    // ================================

    function addToWhitelist(
        address token,
        address[] calldata users
    ) external;

    function removeFromWhitelist(
        address token,
        address[] calldata users
    ) external;

    // ================================
    // PARTICIPANT READ
    // ================================

    function getParticipantCount(
        address token
    ) external view returns (uint256);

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
        );

    // ================================
    // FINALIZE / CLAIM
    // ================================

    function claimTokens(address token) external;

    function getRefund(address token) external;

    function distributeTokens(
        address token,
        uint256 limit
    ) external returns (uint256 remaining);

    function finalizeSaleAndDistribute(
        address token,
        uint256 limit
    ) external returns (uint256 remaining);

    // ================================
    // DISTRIBUTION PROGRESS
    // ================================

    function getTokenDistributionProgress(
        address token
    )
        external
        view
        returns (
            uint256 distributed,
            uint256 total
        );
}