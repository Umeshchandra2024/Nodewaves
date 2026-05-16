// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";

interface INodeNFT {
    function ownerOf(uint256 tokenId) external view returns (address);
}

contract VaultBridge is Ownable {
    INodeNFT public nodeNFT;

    // assigned stake per tokenId
    mapping(uint256 => uint256) public assignedStake;

    // tier thresholds (example values)
    uint256[] public thresholds = [1000 ether, 5000 ether, 15000 ether, 50000 ether, 150000 ether];

    enum Tier { None, Bronze, Silver, Gold, Platinum, Diamond }

    event Assigned(uint256 indexed tokenId, uint256 amount);

    constructor(address _nodeNFT) {
        nodeNFT = INodeNFT(_nodeNFT);
    }

    // Assign amount to a node; in production this should be called only by the staking contract
    function assignStakeToNode(uint256 tokenId, uint256 amount) external onlyOwner {
        assignedStake[tokenId] += amount;
        emit Assigned(tokenId, amount);
    }

    function getTier(uint256 tokenId) public view returns (Tier) {
        uint256 s = assignedStake[tokenId];
        if (s >= thresholds[4]) return Tier.Diamond;
        if (s >= thresholds[3]) return Tier.Platinum;
        if (s >= thresholds[2]) return Tier.Gold;
        if (s >= thresholds[1]) return Tier.Silver;
        if (s >= thresholds[0]) return Tier.Bronze;
        return Tier.None;
    }

    // Returns multiplier in fixed point 1e18
    function getVaultMultiplier(uint256 tokenId, bool isFounder) external view returns (uint256) {
        Tier t = getTier(tokenId);
        if (t == Tier.None) return 1e18;

        // Example table: Lite max 1.5x, Founder up to 5x
        if (!isFounder) {
            if (t == Tier.Bronze) return 11e17; // 1.1x
            if (t == Tier.Silver) return 12e17; // 1.2x
            if (t == Tier.Gold) return 15e17; // 1.5x
        } else {
            if (t == Tier.Bronze) return 12e17; // 1.2x
            if (t == Tier.Silver) return 15e17; // 1.5x
            if (t == Tier.Gold) return 2e18; // 2x
            if (t == Tier.Platinum) return 35e17; // 3.5x
            if (t == Tier.Diamond) return 5e18; // 5x
        }
        return 1e18;
    }
}
