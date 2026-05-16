# NodeWaves — Participation Economy Prototype

This repository contains an architecture document and Solidity prototype contracts for the NodeWaves intern task: mapping node licenses to NFTs, reward distribution by proof-of-action, and vault assignment bridge.

What is included:
- `docs/architecture.md` — system architecture, formulas, verification approaches
- `contracts/NodeNFT.sol` — ERC-721 node NFT prototype
- `contracts/RewardEngine.sol` — reward calculation and halving logic prototype
- `contracts/VaultBridge.sol` — vault assignment and multiplier logic prototype

How to use (intern prototype):
1. Review `docs/architecture.md` for system reasoning and formulas.
2. Inspect contracts in `contracts/` for core logic and example functions.
3. Optionally compile/deploy for experiments (recommended testnets / Polygon testnet).

Notes: These contracts are simplified prototypes focused on architecture and core logic; they are NOT production-ready and lack full security hardening and optimizations.
