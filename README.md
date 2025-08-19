# Arbitrum Confession & Forgiveness dApp (Foundry + React)

A **full-stack decentralized application (dApp)** that lets users confess regrets, seek forgiveness, and distribute ETH based on community interactions. Confessions cost **0.001 ETH**, forgiveness costs **0.0001 ETH**, and outcomes are resolved after **3 days** or when the forgiveness threshold is met.

This contract implements **transparent confession mechanics**, ETH distribution, and an optional treasury system for donations and platform sustainability.  
**Deployed on:** Sepolia Arbitrum

---

## 🧩 How It Works

1. **Confessing Regrets**  
   - Users submit a **confession** (≤280 characters) by sending **0.001 ETH**.  
   - Each confession has a **deadline of 3 days** for forgiveness contributions.  
   - Confessions are stored with a unique `id` and linked to the confessor’s address.  

2. **Forgiveness Mechanism**  
   - Other users can forgive confessions by sending **0.0001 ETH**.  
   - Each user can forgive a confession only **once**.  
   - Forgiveness is capped at **12 users** (forgiveness threshold).  

3. **Resolution**  
   - After 3 days or when the threshold is reached, confessions are resolved:  
     - If **forgiven (threshold met)**: confessor receives **deposit + 10% of forgiveness ETH**.  
     - If **partially forgiven**: forgiveness ETH is split among forgivers.  
     - If **no forgiveness**: confession amount is split between confessor and treasury.  

4. **Treasury & Donations**  
   - A **treasury** receives unclaimed funds and donations.  
   - Only the treasury can withdraw accumulated funds.  

---

## ✨ Features

- **ETH-backed confessions** — users commit a small amount for accountability.  
- **Forgiveness voting** — decentralized peer review determines outcome.  
- **Time-bound resolutions** — 3-day forgiveness period ensures finality.  
- **Transparent ETH distribution** — on-chain calculation of payouts.  
- **Treasury system** — optional donations and unclaimed funds collection.  
- **Reentrancy-safe** — nonReentrant modifier prevents attacks.  
- **Paused state** — treasury can pause interactions if needed.  
- **Live** — Sepolia Arbitrum.

---

## 🛠 Tech Stack

### Smart Contracts (Backend)
- **Solidity 0.8.27** — ProofOfRegret contract logic.  
- **Foundry / Hardhat** — testing and deployment.  
- **Network:** Sepolia & Arbitrum  

### Frontend (App)
- **React + TypeScript + Vite** — modern frontend framework and tooling.  
- **wagmi + viem + ethers** — wallet integration and contract interactions.  
- **@tanstack/react-query** — async data fetching and caching.  
- **Zustand** — global state management.    
- **Lucide, Framer Motion, Canvas Confetti** — polished UI/UX and animations.  
- **React Router DOM** — SPA navigation.  
- **SweetAlert2, React Tooltip, React Spinners** — user feedback & notifications.

---

## 📂 Project Structure

```text
proof-of-regret/
├── contracts/              # Solidity smart contracts
├── frontend/               # React + TypeScript frontend
