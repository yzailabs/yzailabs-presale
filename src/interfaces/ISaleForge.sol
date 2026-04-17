// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface ISaleForge {

    struct SaleParams {
        bytes32 salt;
        uint256 startTime;
        uint256 endTime;
        uint256 minBuy;
        uint256 maxBuy;
        uint256 dexId;
        uint256 raiseAmt;
        uint16 taxRate;
        bool enableWhitelist;
        string meta;
        string name;
        string symbol;
        address beneficiary;
        uint64 taxDuration;
        uint64 antiFarmerDuration;
        uint16 mktBps;
        uint16 deflationBps;
        uint16 dividendBps;
        uint16 lpBps;
        uint256 minimumShareBalance;
    }

    function createSale(SaleParams calldata params)
        external
        payable
        returns (address token, address saleProxy);

    function cancelSale(address token) external;
}