// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IRevenueSplitEngine {
    function registerToken(
        address token,
        address creator,
        uint16 mktBps
    ) external;
}