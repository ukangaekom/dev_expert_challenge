# Load environment variables from .env file
-include .env
export

.PHONY: help install compile deploy simulate clean

help: ## Show this help message
	@echo "Usage: make [target]"
	@echo ""
	@echo "Targets:"
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z_-]+:.*?## / {printf "  %-15s %s\n", $$1, $$2}' $(MAKEFILE_LIST)


install: ## Install dependencies (Foundry for contracts, Bun for workflow)
	@echo "=> Installing CRE Workflow dependencies..."
	@cd my-workflow && bun install
	@echo "=> Checking if Foundry (forge) is installed..."
	@if ! command -v forge >/dev/null 2>&1; then \
		echo "Foundry is not installed. Please run: curl -L https://foundry.paradigm.xyz | bash && foundryup"; \
		exit 1; \
	fi
	@if [ ! -f .env ]; then cp .env.example .env; echo "=> Created .env file. Please fill in your secrets!"; fi
	@if [ ! -f my-workflow/secrets.yaml ]; then cp my-workflow/secrets.yaml.example my-workflow/secrets.yaml; fi
	@echo "=> Installation complete!"


compile: ## Compile the Solidity smart contract
	@echo "=> Compiling Snapshot.sol..."
	cd contracts && forge install OpenZeppelin/openzeppelin-contracts && forge build 


deploy: ## Deploy the Snapshot smart contract to Sepolia
	@bash -c '\
		echo "=> Interactive Deployment and Verification for Snapshot.sol <="; \
		read -s -p "Enter PRIVATE_KEY (hidden): " pk; echo ""; \
		read -p "Enter RPC_URL: " rpc; \
		read -p "Enter FORWARDER_ADDRESS: " fwd; \
		if [ -z "$$pk" ] || [ -z "$$rpc" ] || [ -z "$$fwd" ]; then \
			echo "Error: PRIVATE_KEY, RPC_URL, and FORWARDER_ADDRESS must all be provided!"; \
			exit 1; \
		fi; \
		echo "=> Deploying and Verifying Snapshot.sol..."; \
		cd contracts && FORWARDER_ADDRESS=$$fwd forge script script/snapshot.s.sol:SnapshotScript \
			--rpc-url $$rpc \
			--private-key $$pk \
			--broadcast \
			--verify \
			--verifier sourcify \
			-vvvv \
	'


generate_one_password: ## Generate the Op for 1password Reference to Hide your Private Key




simulate: ## Run the CRE workflow simulation
	@echo "=> Simulating the CRE Workflow..."
	@cd my-workflow && cre workflow simulate my-workflow --broadcast --target staging-settings


clean: ## Remove build artifacts
	@echo "=> Cleaning up..."
	cd contracts && forge clean
	rm -rf my-workflow/node_modules
