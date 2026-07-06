# Snapshot Smart Contract

This project contains the `Snapshot.sol` smart contract and its accompanying test suite. This contract is designed to securely record asset price snapshots (typically sourced from Chainlink Price Feeds) on-chain.

## Contract Explanation

The `Snapshot` contract acts as a secure, immutable storage registry for asset price records.

### Key Features
- **Data Structure (`ISnapshot.Record`)**: Stores critical information for an asset snapshot, including:
  - `token`: The string symbol or name of the token (e.g., "ETH").
  - `price`: The recorded price of the asset.
  - `blockNumber`: The block number at which the snapshot was captured.
  - `timestamp`: The timestamp of the snapshot.
- **Access Control (`onlyForwarder`)**: The contract utilizes a "Forwarder" pattern. Only a single authorized `forwarder` address (set during contract deployment) is permitted to write new snapshots. This ensures that unauthorized actors cannot manipulate the core price data.
- **Mapping Storage**: The snapshots are stored in a `marketRecords` mapping (`address => Snapshot.Record`), ensuring rapid, O(1) reads for the most recently recorded data of any given token address.
- **Event Emitting (`SnapshotUpdated`)**: Every time a new snapshot is successfully recorded, a `SnapshotUpdated` event is emitted. This allows off-chain applications and indexers to easily listen for state changes.

## Setup Instructions

This project is built using [Foundry](https://book.getfoundry.sh/), a blazing fast, portable, and modular toolkit for Ethereum application development.

### Prerequisites
Make sure you have Foundry installed. If not, run:
```bash
curl -L https://foundry.paradigm.xyz | bash
foundryup
```

### Build
To compile the smart contract, navigate into the `contracts/` directory and run the forge build command:

```bash
forge build
```

## Deployment (Testnet)

This contract is designed to be deployed to an Ethereum testnet such as Sepolia. The repository already includes a deployment script in `script/snapshot.s.sol` that deploys `Snapshot` with the configured `forwarder` address.

### Prerequisites
- A wallet with testnet ETH
- A Sepolia RPC URL (for example from Alchemy or Infura)
- The forwarder address that will be authorized to call `snapshot`

### Prepare Environment Variables
From the project root, copy `.env.example` to `.env` and fill in:

- `PRIVATE_KEY`
- `RPC_URL`
- `FORWARDER_ADDRESS`

### Deploy the Contract
From the repository root, run:

```bash
make compile
make deploy
```

This uses the deployment flow defined in the root `Makefile` and broadcasts the contract to the configured network.

You can also deploy directly with Foundry:

```bash
cd contracts
FORWARDER_ADDRESS=<your_forwarder_address> forge script script/snapshot.s.sol:SnapshotScript \
  --rpc-url <your_sepolia_rpc> \
  --private-key <your_private_key> \
  --broadcast -vvvv
```

The deployment script will print the deployed contract address.

### Connect the Workflow
After deployment, copy the new contract address into the workflow configuration files:

- `my-workflow/config.staging.json`
- `my-workflow/config.production.json`

Update the `snapshotContract` field with the newly deployed address.

Then run the workflow against the deployed contract:

```bash
cd my-workflow
cre workflow simulate my-workflow --broadcast
```

## Testing

The project includes a robust Foundry test suite (`test/snapshot.t.sol`) to validate the contract's logic, security, and edge cases.

### Test Coverage Includes:

- **Constructor Tests**: Validates that the `forwarder` is properly assigned and that the contract securely reverts if deployed with a zero-address forwarder.
- **Access Control Tests (`test_RevertIf_SnapshotCalledByNonForwarder`)**: Uses Foundry's Fuzzing capabilities to inject hundreds of random caller addresses and rigorously prove that **only** the authorized forwarder can execute state-modifying functions.
- **Fuzzing & Data Integrity (`test_Fuzz_SnapshotCalledByForwarder`)**: Thoroughly fuzz-tests the core `snapshot` function with randomized token addresses, symbols, prices, and timestamps to ensure data is safely packed and event arguments map perfectly without corruption.
- **State Updates & Multi-Asset Tracking**: Tests that the mapping securely handles sequential updates to a single asset, as well as parallel tracking of multiple independent token assets (e.g., ETH and LINK) without conflict.
- **Default Returns (`test_ReadNonExistentSnapshot`)**: Confirms that querying a non-existent token address safely returns a zero-state struct rather than reverting.

### Running the Tests
To execute the full test suite, run:

```bash
forge fmt
forge install
forge test
```
