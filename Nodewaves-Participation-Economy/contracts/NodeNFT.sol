// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract NodeNFT is ERC721, Ownable {
    enum NodeType { Lite, Founder }

    struct NodeInfo {
        NodeType nodeType;
        uint8 baseWeight; // Lite=1, Founder=3
        uint16 reputationScore; // placeholder for future logic
        uint256 createdAt;
    }

    uint256 public nextId = 1;
    mapping(uint256 => NodeInfo) public nodes;

    event Minted(address indexed owner, uint256 indexed tokenId, NodeType nodeType);

    constructor() ERC721("NodeWaves Node", "NWSNODE") {}

    function mintLiteNode(address to) external onlyOwner returns (uint256) {
        return _mintNode(to, NodeType.Lite);
    }

    function mintFounderNode(address to) external onlyOwner returns (uint256) {
        return _mintNode(to, NodeType.Founder);
    }

    function _mintNode(address to, NodeType t) internal returns (uint256) {
        uint256 id = nextId++;
        _safeMint(to, id);
        nodes[id] = NodeInfo({
            nodeType: t,
            baseWeight: t == NodeType.Lite ? 1 : 3,
            reputationScore: 0,
            createdAt: block.timestamp
        });
        emit Minted(to, id, t);
        return id;
    }

    function getNodeWeight(uint256 tokenId) external view returns (uint8) {
        return nodes[tokenId].baseWeight;
    }

    // Placeholder setter for reputation (onlyOwner or governance in real contract)
    function setReputation(uint256 tokenId, uint16 score) external onlyOwner {
        nodes[tokenId].reputationScore = score;
    }
}
