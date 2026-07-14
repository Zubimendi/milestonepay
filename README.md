# MilestonePay

An onchain escrow for freelance milestone payments, built for the BuildAnything
"Spark" hackathon on Monad.

**The problem:** freelance milestone agreements run on trust. Client says
"I'll pay when it's done," freelancer delivers, then it's chasing payment or
arguing about whether it's really done.

**The solution:** client locks funds for a milestone in a smart contract.
Freelancer marks it complete. Client approves, funds release instantly. If
the client goes silent past the deadline, the freelancer can trigger release
themselves. If the freelancer never delivers, the client can reclaim funds
after the deadline.

## Contract: `contracts/MilestonePay.sol`

State machine per milestone: `Funded -> MarkedComplete -> Released` (happy
path), with `Refunded` as the client-protection branch if nothing gets
delivered.

Functions:
- `createMilestone(freelancer, deadlineInDays, description)` — payable, client calls this to open + fund a milestone
- `markComplete(id)` — freelancer only
- `approve(id)` — client only, releases funds to freelancer
- `autoRelease(id)` — anyone can call once the deadline passes, if freelancer marked complete and client never approved
- `refund(id)` — client only, reclaims funds if freelancer never marked complete before the deadline
- `getClientMilestones(address)` / `getFreelancerMilestones(address)` — view helpers for the frontend

## Setup (run this locally, not in a sandboxed environment)

```bash
npm install
cp .env.example .env
# edit .env: add your wallet's private key and confirm the RPC URL
# against the current Monad docs (linked from the hackathon page) —
# testnet RPC URLs and chain IDs occasionally change.
npx hardhat compile
```

## Get testnet funds

Use the Testnet Faucet linked on the hackathon page to fund your deployer
wallet with MON before deploying.

## Deploy to Monad testnet

```bash
npx hardhat run scripts/deploy.js --network monadTestnet
```

Copy the printed contract address — you'll need it for:
- The frontend config
- The hackathon submission form ("Contract address" field)

## Verify the contract

Follow the "How to verify a smart contract" guide linked on the hackathon
page, using the same address.

## Next steps (not included yet)

- Frontend (React + wagmi/viem + wallet connect) reading/writing to this contract
- Deploy frontend somewhere public for the "Project URL" field
- Record the 3-minute demo video
- Write up Problem/Solution copy for the submission form

Ask Claude to build the frontend next once you've deployed and have a real
contract address to wire it to.
