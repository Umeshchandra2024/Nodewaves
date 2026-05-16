# NodeWaves Participation Economy — Architecture

## 1. Introduction

Purpose: define core architecture and logic for evolving Node licenses into NFT-backed participation assets, on-chain reward distribution (proof-of-action), and a vault bridge that assigns staking to node identities.

Scope: design and prototype Solidity logic (ERC-721 node NFTs, Reward Engine, Vault Bridge). Focus is architecture and core logic, not production deployment.

Assumptions:
- Single token: NWS on Polygon L2
- Two node types: Lite (weight 1), Founder (weight 3)
- Vault tiers: Bronze, Silver, Gold, Platinum, Diamond (multipliers up to 5x for Diamond Founder)
- Rewards distributed per-cycle (daily) based on points

## 2. System Overview

Actors:
- User wallet
- Node license owner (maps to NFT)
- Staking pool (General Staking)
- Vaults (node-linked)
- Reward Engine contract

High-level flow:
1. User holds a Node License (off-chain or on-chain temporary license) and may convert into an ERC-721 via mint functions.
2. User stakes NWS in General Staking contract (outside scope) and may assign a portion to a Node via VaultBridge.
3. Each reward cycle, RewardEngine calculates daily points per node using activity proofs, node weight, vault multiplier and halving multiplier.
4. RewardEngine emits distribution events and records points per tokenId for claim settling.

## 3. Contract Structure

- `NodeNFT.sol` — ERC-721 representing Node licenses; stores nodeType, baseWeight, reputationalScore placeholder, and basic meta.
- `RewardEngine.sol` — Stateless calculations + state for epochs: active checks, halving schedule, and per-token pending points.
- `VaultBridge.sol` — Assigns a portion of general staking balance to a tokenId, enforces tier thresholds, computes vault multiplier.

Interactions:
- `VaultBridge.assignStakeToNode(tokenId, amount)` called by user (or staking contract) after staking.
- `RewardEngine.calculateDailyPoints(tokenId, activityData)` invoked by off-chain relayer/oracle or called by keeper to register activity proofs.
- `NodeNFT` is queried for node weight and reputationalScore by `RewardEngine` and `VaultBridge`.

## 4. Data Models & Formulas

Node struct (stored in `NodeNFT`):
- `nodeType` : enum {Lite, Founder}
- `baseWeight` : uint8 (Lite=1, Founder=3)
- `reputationScore` : uint16 (placeholder for future drops)

Vault tiers thresholds (example, configurable):
- Bronze: 1,000 NWS
- Silver: 5,000 NWS
- Gold: 15,000 NWS
- Platinum: 50,000 NWS
- Diamond: 150,000 NWS

Reward formula (per-cycle points):

DailyPoints = ActivityPoints × NodeWeight × VaultMultiplier × HalvingMultiplier

Where:
- ActivityPoints: computed from on-chain-verified actions or signed heartbeats (0 if active < 6 hours)
- NodeWeight: 1 (Lite) or 3 (Founder)
- VaultMultiplier: 1.0..5.0 depending on tier and nodeType
- HalvingMultiplier: e.g., 1 / (2^halvingCount)

Example: activity 100 points × 3 (Founder) × 2.5 (Diamond vault) × 0.5 (after one halving) = 375 points

## 5. Halving Mechanism

- Configure `genesisTimestamp` and `halvingPeriodSeconds` (e.g., 365 days or custom shorter test period).
- `halvingCount = floor((now - genesis) / halvingPeriod)`
- `halvingMultiplier = 1 / (2 ** halvingCount)`

## 6. Active Status Verification (on-chain discussion)

Three practical approaches:

1. Oracle-Based
- A trusted relayer verifies uptime and submits proofs to `RewardEngine.registerActivity(tokenId, proof)`. Proof may include signed logs and aggregated active seconds.
- Pros: simple on-chain verification, aggregator reduces gas. Cons: trust in relayer/oracle; needs decentralization via multiple oracles.

2. Signed Heartbeats
- Each node operator periodically signs a heartbeat with a nonce and timestamp: `sig = sign(walletPrivKey, tokenId||timestamp||nonce)` and submits to an on-chain `submitHeartbeat(sig, tokenId, timestamp)` which verifies signature and aggregates active duration.
- Pros: non-custodial, directly attributable. Cons: requires off-chain process to sign and submit; gas costs for frequent submits.

3. Snapshot / Checkpoint Verification
- Backend snapshots node metrics (e.g., pings) and submits merkle-root + sparse proof to `RewardEngine` once per cycle. Contract verifies merkle inclusion for each node.
- Pros: gas-efficient for many nodes; reduces on-chain per-node submits. Cons: requires off-chain snapshot system and merkle proof generation.

Design recommendation: start with Signed Heartbeats or periodic Oracle aggregation. For an intern prototype, design contracts that accept `registerActivity(tokenId, activeSeconds, attestation)` and allow pluggable verification hooks.

6.1 6-hour minimum rule
- If `activeSeconds < 6 * 3600` within the cycle, award 0 ActivityPoints.

## 7. Vault Assignment & Tier Logic

`VaultBridge.assignStakeToNode(address owner, uint256 tokenId, uint256 amount)`
- Verifies ownership and that `amount` is transferable from user's general staking balance.
- Stores `assignedStake[tokenId] += amount`.
- `getTier(tokenId)` compares `assignedStake[tokenId]` with thresholds and returns tier.
- `getVaultMultiplier(tokenId)` returns multiplier table combined with nodeType caps (Lite nodes have smaller max multipliers).

Example multipliers:
- Lite: Bronze..Gold (max 1.5x)
- Founder: Bronze..Diamond (max 5x)

## 8. Security & Anti-Abuse

- Anti-double-assignment: only allow assigning stake already staked in General Staking contract (bridge mediated).
- Ownership checks for tokenId-based operations.
- Rate limits on activity submissions to avoid spam.
- Slashing/penalties: future feature to decrease `reputationalScore` on proven misbehavior.

## 9. Future Scalability

- Use batched activity submissions (merkle roots) for gas efficiency.
- Off-chain indexer and relayer network for collecting node telemetry.
- On-chain governance to tune thresholds/multipliers.

## 10. Files in this prototype
- `contracts/NodeNFT.sol`
- `contracts/RewardEngine.sol`
- `contracts/VaultBridge.sol`
- `README.md` (overview + run instructions)

---
References:
- NodeWaves site: https://betanodewaves.com
- CoinMarketCap: https://coinmarketcap.com/currencies/nodewaves/
