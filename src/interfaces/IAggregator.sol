// SPDX-License-Identifier: MIT

pragma solidity 0.8.30;

interface IAggregator {
    function latestRound() external view returns (uint256);
    function decimals() external view returns (uint8);
}