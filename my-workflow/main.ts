import {
    cre, HTTPPayload, Runner,
    type Runtime, getNetwork, decodeJson,
    protoBigIntToBigint,
    encodeCallMsg, bytesToHex,
    hexToBase64,
    TxStatus
} from "@chainlink/cre-sdk";
import {
    decodeFunctionResult, parseAbi,
    zeroAddress, encodeAbiParameters,
    parseAbiParameters,
    Address
} from "viem";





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
    price: bigint;
    blockNumber: bigint;
    updatedAt: bigint;
};

type Token = {
    token: string;
    address: string;
};




// ================= CAPABILITIES ==========================================


// ────────────────────────────────────────────────────────────────────────────────────────
//                            Function Independent Capabilites
// ────────────────────────────────────────────────────────────────────────────────────────



//Initialize Http Capability
const http = new cre.capabilities.HTTPCapability();




// =============== TRIGGERS =================================================


// @dev This is the constant carrying the business logic for the Http Trigger
const onHttpTrigger = async (runtime: Runtime<Config>, req: HTTPPayload): Promise<any> => {

    runtime.log("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
    runtime.log("🚀 SNAPSHOT WORKFLOW STARTED🚀")
    runtime.log("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")


    // _______________________ Step 1: Check Trigger Input Validation ________________________________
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
        // Step 2: Initialize and Call EVM read on a Specified EVM
        // ─────────────────────────────────────────────────────────────



        const tokenSnapShot = await read_token_snapshot(runtime, inputData);




        // ─────────────────────────────────────────────────────────────
        // Step 3: Initialize and Execute Evm Write on a Specified EVM Chain
        // ─────────────────────────────────────────────────────────────

        const updateSnapshotTxHash = write_token_snapshot(runtime, tokenSnapShot, inputData);


        return {
            status: "Success",
            snapshot: tokenSnapShot,
            TxHash: updateSnapshotTxHash
        };




    } catch (err: any) {
        runtime.log(`[ERROR]: ${err.message}`);
        return `Error: ${err.message}`;
    }


};




// =============================== ONCHAIN FUNCTIONS ============================================



// ────────────────────────────────────────────────────────────────────────────────────────
//                            Read Onchain Functions
// ────────────────────────────────────────────────────────────────────────────────────────


async function read_token_snapshot(
    runtime: Runtime<Config>,
    token: Token
): Promise<SnapShot> {

    const evmConfig = runtime.config.evms[0];

    runtime.log(`=================== Reading the price of ${token.token} from ${evmConfig.chainSelectorName}=================`);





    const network = getNetwork({
        chainFamily: "evm",
        chainSelectorName: evmConfig.chainSelectorName,
        isTestnet: evmConfig.isTestnet,
    })

    if (!network) {
        throw new Error(`Unknown chain: ${evmConfig.chainSelectorName}`);
    }

    // Initialize EVM Read Capabaility
    const evm = new cre.capabilities.EVMClient(BigInt(network.chainSelector.selector));

    runtime.log(`[Step 2] Reading Snapshot from Target chain: ${evmConfig.chainSelectorName}`);



    const snapshotContract = evmConfig.snapshotContract;
    const feedAddress = token.address;

    const latestRoundDataAbi = parseAbi(
        ["function latestRoundData() external view returns (uint80 roundId, int256 answer, uint256 startedAt, uint256 updatedAt, uint80 answeredInRound)"]
    );
    const data = evm.callContract(runtime, {
        call: encodeCallMsg({
            from: zeroAddress as `0x${string}`,
            to: feedAddress as `0x${string}`,
            data: "0xfeaf968c" // hex for latestRoundData()
        })
    }).result();

    const decoded = decodeFunctionResult({
        abi: latestRoundDataAbi,
        functionName: "latestRoundData",
        data: bytesToHex(data.data)
    }) as [bigint, bigint, bigint, bigint, bigint];


    // Extract required values from decoded onchain information.
    const price = decoded[1];
    const updatedAt = decoded[3];


    // =============Triggering Log to get Block Number and Timestamp and Decode ============

    const latestHeader = evm.headerByNumber(runtime, {}).result();
    const blockNumber = protoBigIntToBigint(latestHeader.header!.blockNumber!) as BigInt;


    // Extracting of Data to Write to the Smart Contract
    runtime.log(`[Step 3] Writing to Snapshot Contract address: ${evmConfig.snapshotContract}`);

    let snapshotRecord: SnapShot = {
        token: token.token,
        price: price as bigint,
        blockNumber: blockNumber as bigint,
        updatedAt: updatedAt as bigint
    }

    runtime.log(`[Step 4] Returning snapshot data...`);


    return snapshotRecord;

}




// ────────────────────────────────────────────────────────────────────────────────────────
//                            Write Onchain Functions
// ────────────────────────────────────────────────────────────────────────────────────────


function write_token_snapshot(
    runtime: Runtime<Config>,
    snapshot: SnapShot,
    inputData: Token
): string {

    const evmConfig = runtime.config.evms[0];

    runtime.log(
        `===========Updating  ${inputData.token} on Snapshot Contract: ${evmConfig.snapshotContract} on ${evmConfig.chainSelectorName} ================`
    );




    const network = getNetwork({
        chainFamily: "evm",
        chainSelectorName: evmConfig.chainSelectorName,
        isTestnet: evmConfig.isTestnet,
    })

    if (!network) {
        throw new Error(`Unknown chain name: ${evmConfig.chainSelectorName}`);
    }

    // Initialize EVM Write Capabaility
    const evmClient = new cre.capabilities.EVMClient(network.chainSelector.selector);




    const snapshotWriteData = encodeAbiParameters(
        parseAbiParameters("address token,string token, uint256 price, uint256 blockNumber, uint256 timestamp"),
        [
            inputData.address as Address,
            snapshot.token,
            snapshot.price,
            snapshot.blockNumber,
            snapshot.updatedAt
        ]

    );


    runtime.log(`Generating Report to the Snapshot Contract ${evmConfig.snapshotContract}`);

    // Generate a signed Runtime Report
    const snapshotUpdateReport = runtime.report(
        {
            encodedPayload: hexToBase64(snapshotWriteData),
            encoderName: "evm",
            signingAlgo: "ecdsa",
            hashingAlgo: "keccak256"
        }).result();



    const writeSnapshotReport = evmClient.writeReport(
        runtime,
        {
            receiver: evmConfig.snapshotContract,
            report: snapshotUpdateReport,
            gasConfig: {
                gasLimit: evmConfig.gasLimit
            }
        }).result();



    runtime.log(`======== Waiting for Report Response =============`);
    if (writeSnapshotReport.txStatus === TxStatus.SUCCESS) {
        const txHash = bytesToHex(writeSnapshotReport.txHash || new Uint8Array(32));
        runtime.log(`Snapshot Update Successful: ${txHash}`);

        // @dev Change the explorer link to be based on the specified Chain you use and include the transaction Hash
        runtime.log(`View verified Proof at https://sepolia.etherscan.io/tx/${txHash}`);

        return txHash;

    } else {

        throw new Error(`Transaction Failed with status: ${writeSnapshotReport.txStatus}`);


    }







}




// =============================== OFF-CHAIN FUNCTIONS ============================================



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
