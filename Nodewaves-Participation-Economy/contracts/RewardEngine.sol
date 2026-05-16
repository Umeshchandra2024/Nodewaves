// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/math/Math.sol";

interface INodeNFT {
    function ownerOf(uint256 tokenId) external view returns (address);
    function getNodeWeight(uint256 tokenId) external view returns (uint8);
}

contract RewardEngine is Ownable {
    INodeNFT public nodeNFT;

    uint256 public genesisTimestamp;
    uint256 public halvingPeriodSeconds; // e.g., 365 days

    // simple storage of accumulated points per tokenId
    mapping(uint256 => uint256) public points;

    event ActivityRegistered(uint256 indexed tokenId, uint256 activityPoints, uint256 awardedPoints);

    constructor(address _nodeNFT, uint256 _genesis, uint256 _halvingPeriodSeconds) {
        nodeNFT = INodeNFT(_nodeNFT);
        genesisTimestamp = _genesis;
        halvingPeriodSeconds = _halvingPeriodSeconds;
    }

    // Called by off-chain relayer/oracle or owner to register activity for a token
    // activeSeconds: total seconds active in cycle; activityPoints: normalized activity score
    function registerActivity(uint256 tokenId, uint256 activeSeconds, uint256 activityPoints, bytes calldata /*attestation*/ ) external onlyOwner {
        // 6-hour minimum rule
        if (activeSeconds < 6 * 3600) {
            emit ActivityRegistered(tokenId, 0, 0);
            return;
        }

        uint8 weight = nodeNFT.getNodeWeight(tokenId);

        uint256 vaultMultiplier = 1e18; // placeholder: VaultBridge should provide multiplier in real flows

        uint256 halvingMul = getHalvingMultiplier(); // Q. scaled by 1e18

        // awardedPoints scaled: activityPoints * weight * vaultMultiplier * halvingMul / 1e36
        uint256 awarded = (activityPoints * weight) * halvingMul / 1e18; // simplified: assumes vault multiplier applied off-chain

        points[tokenId] += awarded;

        emit ActivityRegistered(tokenId, activityPoints, awarded);
    }

    function getHalvingMultiplier() public view returns (uint256) {
        if (halvingPeriodSeconds == 0 || block.timestamp < genesisTimestamp) return 1e18;
        uint256 elapsed = block.timestamp - genesisTimestamp;
        uint256 count = elapsed / halvingPeriodSeconds;
        // halving multiplier as fixed-point 1e18 / (2**count)
        if (count >= 60) return 0; // practically zero
        return 1e18 / (2 ** count);
    }

    // helper read
    function pendingPoints(uint256 tokenId) external view returns (uint256) {
        return points[tokenId];
    }
}
