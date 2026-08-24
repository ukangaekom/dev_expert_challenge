# 🌟 Chainlink CRE Project: The Magic Price Messenger 🌟

Welcome! If you are looking at this project, you might be wondering what it does. Don't worry! We are going to explain it so simply that even a 5-year-old could understand. 🎈

---

## 📖 The Story

Imagine you have a **Magic Notebook** (a Smart Contract) that lives on the internet. You want to write down the price of an apple (Ethereum) inside this notebook. But you don't want just *anyone* writing in your notebook, and you want to make sure the price is 100% correct!

Here is our team that makes this happen:
1. **The Weather Reporter (Chainlink Data Feed):** A very smart person on the internet who always knows the exact, real-time price of apples (ETH).
2. **The Robot Messenger (Chainlink CRE Workflow):** A little robot we programmed.
3. **The Magic Notebook (Snapshot Smart Contract):** The place where we write down the price safely.

### How it works:
1. **Poke the Robot!** You send a secret message (an HTTP Request) to the Robot Messenger saying: *"Hey! Go find the price of ETH!"*
2. **Asking the Reporter:** The Robot wakes up, runs to the Weather Reporter, and asks: *"What is the price of ETH right now?"* 
3. **Double Checking:** The Robot doesn't just ask for the price; it also looks at the Reporter's clock (the *Block Number*) to see exactly *when* the reporter updated that price.
4. **Writing it down:** The Robot runs to the Magic Notebook. The notebook checks if it's *really* our trusted Robot (the **Forwarder Check**). Since it is, the notebook allows the Robot to write down the Token Name ("ETH"), the Price, the Exact Time, and the Exact Clock Tick (Block Number).

And that's it! You have successfully saved the true price of ETH in your magic notebook! 🎉

### The Data Flow Architecture of Chainlink Runtime Snapshot Demo

<p align="center">
  <img src="./public/chainlinkruntime_pricefeed_write.svg" alt="Agent Image" width="800" style="max-width: 100%;">
</p>




### Installing Bun on Workflow

```bash
    bun install --cwd ./my-workflow
```

**Expected output**
```bash

bun install v1.3.6 (d530ed99)

$ bunx cre-setup
[cre-sdk-javy-plugin] Detected platform: linux, arch: x64
[cre-sdk-javy-plugin] Using cached binary: /home/ekomabasi/.cache/javy/v8.1.0/linux-x64/javy
✅ CRE TS SDK is ready to use.

Checked 44 installs across 40 packages (no changes) [158.00ms]
```


### Simulating Workflow
To run the workflow simulation explicitly, use the following exact command from the root directory:

```bash
cd my-workflow && cre workflow simulate my-workflow --broadcast
```

**Expected output**
```bash

```

---

## 🛠️ Let's Build It! (Instructions for Big Kids)

We have created a super easy `Makefile` to help you do all the hard work automatically. 

### Step 1: Get Your Tools Ready (Install)
Open your terminal and type:
```bash
make install
```
*What this does:* This downloads all the tools (Bun and Foundry) our Robot needs to work. It also creates a secret file called `.env` for you.

### Step 2: Hide Your Secrets
Open the `.env` file that was just created. You need to put your secret keys in there:
*   `PRIVATE_KEY`: Your wallet's secret password (Never share this!).
*   `RPC_URL`: Your connection to the blockchain (like a bridge).
*   `FORWARDER_ADDRESS`: The address of the Robot (the CRE node) that is allowed to write in your notebook.

### Step 3: Build the Magic Notebook (Compile)
Type this:
```bash
make compile
```
*What this does:* This translates our human code into computer code that the blockchain can understand.

### Step 4: Send the Notebook to the Internet (Deploy)
Type this:
```bash
make deploy
```
*What this does:* This puts your Magic Notebook onto the Ethereum Sepolia network! When it finishes, it will give you a **Contract Address**. 
*Important:* Copy that new Contract Address and put it inside `my-workflow/config.staging.json` and `my-workflow/config.production.json` so the Robot knows exactly *where* your notebook lives!

### Step 5: Poke the Robot! (Simulate)
Finally, let's see the magic happen! Type:
```bash
make simulate
```
*What this does:* This runs the Robot locally on your computer. You will see it fetch the price, find the block number, and pretend to send it to your Magic Notebook!

---

## 🔍 Nerd Section: How we got the Block Number
Chainlink aggregators give us the price and the time (`updatedAt`), but not the exact block number. To solve this, our workflow uses a clever trick! It looks back at the blockchain's history (using `evm.filterLogs`) to find the exact moment the `AnswerUpdated` event was shouted by the reporter. That gives us the exact, undeniable Block Number! 🧠✨



## Demo



https://github.com/user-attachments/assets/f7bd759b-51d2-4eff-adc0-1db2ec57ed9d




<p align="center">
  <video src="./public/chainlink_snapshot_demo_fast.mp4" controls="controls" width="100%" style="max-width: 800px;">
    Your browser does not support the video tag.
  </video>
</p>

## Transaction Proof

**Sepolia CRE Snapshot Update TxHash:** [**CRE_TxHash**](https://sepolia.etherscan.io/tx/0x30a6c72b2a6716a02c6c2546d2af30fffc2389d638040fe31c2edab0739b610e)

**Sepolia CRE Snapshot Update TxHash 2:** [**CRE_TxHash 2**](https://sepolia.etherscan.io/tx/0xdc9be72a9096383336b470bdd2c5ff0db150f6deaeabab1139834bbc5e7817fc)


**Deployed Contract:** [**Snapshot**](https://sepolia.etherscan.io/address/0x295923b3d9E08624A9B6B03DA8b3DA79e7346718)

**Deployed Contract Hash:** [**SnapshotHash**](https://sepolia.etherscan.io/tx/0x37af4c298d62b37e75c1834b91320b0a88d397396606c09f132de3c8b8f8c177)


## Key Exercise Application
Beyond standard prediction markets, this architecture unlocks high-volume financial instruments—most notably Time-Based Binary Options for Crypto, Commodities, and Forex pairs.

Using Chainlink Runtime Environment (CRE), you can deploy a scalable, multi-chain binary market without liquidity fragmentation or bridge vulnerabilities.

1. **Single-Chain Binary Option Market:**
Binary options pay out based on a strict time-bound condition (e.g., "Will BTC close above $95,000 at 24:00 UTC?").
While standard onchain price feeds can resolve single-chain markets, they require external Web2 scripts or keeper bots to trigger settlement transactions. CRE transforms the smart contract into a self-executing system:

**Decentralized Cron Triggers**: CRE automatically locks the market and fetches offchain snapshot data at exact timestamp boundaries.

**Automated Settlement:** It signs consensus reports and executes resolution onchain—eliminating centralized server management and bot infrastructure costs.

2. **Multi-Chain Binary Option Market:**
Expanding a binary market across multiple blockchains creates a critical challenge: Oracle Desynchronization.
Standard price feeds update at different block times and deviation heartbeats across L2s. At 24:00:00 UTC, the BTC/USD price might record as $95,001 on Arbitrum but $94,999 on Base. This divergence causes conflicting settlement outcomes across chains and opens the protocol to cross-chain latency arbitrage.
