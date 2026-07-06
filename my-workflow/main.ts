import { cre, HTTPPayload, Runner, type Runtime, getNetwork, decodeJson, hexToBase64, protoBigIntToBigint, Workflow, encodeCallMsg, bytesToHex } from "@chainlink/cre-sdk";
import { decodeFunctionResult, parseAbi } from "viem";



// ================ Types ==============================
type Config = {
    evms: Array<{
        snapshotContract: string;
        chainSelectorName: string;
        gasLimit: string;
        isTestnet: boolean;
    }>;
};

type SnapShot = {
    token: string;
    price: BigInt;
    blockNumber: BigInt;
    updatedAt: BigInt;
};

type Token = {
    token: string;
    address: string;
};


// ================= CAPABILITIES ==========================================


//Initialize Http Capability
const http = new cre.capabilities.HTTPCapability();




// =============== TRIGGERS =================================================


// @dev This is the constant carrying the business logic for the Http Trigger
const onHttpTrigger = async (runtime: Runtime<Config>, req: HTTPPayload): Promise<any> => {

    runtime.log("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
    runtime.log("🚀 SNAPSHOT WORKFLOW STARTED🚀")
    runtime.log("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")



    try {

        if (!req.input || req.input.length == 0) {
            runtime.log("[ERROR]: Empty Request Input");
            return "Error: Emtpy Request Input";
        }

        const inputData = decodeJson(req.input) as Token;
        runtime.log(`Receive Snapshot Request for asset ${inputData.token} Price`);

        if (!inputData.token || inputData.token.trim().length === 0) {
            runtime.log("[ERROR]: emtpy token payload");
            return "Error: emtpy token payload";
        }

        if (!inputData.address || inputData.address.trim().length === 0) {
            runtime.log("[ERROR]: emtpy token address payload");
            return "Error: emtpy token address payload";
        }

        // ─────────────────────────────────────────────────────────────
        // Step 2: Initializing EVM read and Evm Write
        // ─────────────────────────────────────────────────────────────

        const evmConfig = runtime.config.evms[0];

        const network = getNetwork({
            chainFamily: "evm",
            chainSelectorName: evmConfig.chainSelectorName,
            isTestnet: evmConfig.isTestnet,
        })

        if (!network) {
            throw new Error(`Unknown chain: ${evmConfig.chainSelectorName}`);
        }

        // Initialize EVM Read & Write Capability
        const evm = new cre.capabilities.EVMClient(BigInt(network.chainSelector.selector));

        runtime.log(`[Step 2] Reading Snapshot from Target chain: ${evmConfig.chainSelectorName}`);



        const snapshotContract = evmConfig.snapshotContract;
        const feedAddress = inputData.address;

        const latestRoundDataAbi = parseAbi(["function latestRoundData() external view returns (uint80 roundId, int256 answer, uint256 startedAt, uint256 updatedAt, uint80 answeredInRound)"]);
        const data = evm.callContract(runtime, {
            call: encodeCallMsg({
                from: "0x0000000000000000000000000000000000000000",
                to: feedAddress as `0x${string}`,
                data: "0xfeaf968c" // hex for latestRoundData()
            })
        }).result();

        const decoded = decodeFunctionResult({
            abi: latestRoundDataAbi,
            functionName: "latestRoundData",
            data: bytesToHex(data.data)
        }) as [bigint, bigint, bigint, bigint, bigint];

        const price = decoded[1];
        const updatedAt = decoded[3];


        // =============Triggering Log to get Block Number and Timestamp============

        const latestHeader = evm.headerByNumber(runtime, {}).result();
        const blockNumber = protoBigIntToBigint(latestHeader.header!.blockNumber!) as BigInt;

        // Extracting of Data to Write to the Smart Contract

        runtime.log(`[Step 3] Writing to Snapshot Contract address: ${evmConfig.snapshotContract}`);

        let snapshotRecord: SnapShot = {
            token: inputData.token,
            price: price as BigInt,
            blockNumber: blockNumber,
            updatedAt: updatedAt
        }

        runtime.log(`[Step 4] Returning snapshot data...`);

        // Removed ethers.Wallet as it causes WASM traps in CRE sandbox
        // Transaction should be submitted by the forwarder using this returned payload

        return {
            status: "Success",
            snapshot: snapshotRecord
        };
    } catch (err: any) {
        runtime.log(`[ERROR]: ${err.message}`);
        return `Error: ${err.message}`;
    }
};



//=============================  WORKFLOWS ======================================

// @dev This workflow handles Trigger for Unauthorized {token:"<NAME>"} request to write snapshots to contract.
const initWorkflow = async (config: Config) => {
    return [
        cre.handler(
            http.trigger({}),
            onHttpTrigger
        )
    ];
};



// ========================= RUNTIME RUNNER =======================================
// @dev this function is the main function where the runtime is declared to run the initialized workflow constant above.
export async function main() {
    const runner = await Runner.newRunner<Config>();
    await runner.run(initWorkflow);
}

main();
