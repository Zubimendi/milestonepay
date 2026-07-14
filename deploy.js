const hre = require("hardhat");

async function main() {
  const MilestonePay = await hre.ethers.getContractFactory("MilestonePay");
  const contract = await MilestonePay.deploy();
  await contract.waitForDeployment();

  const address = await contract.getAddress();
  console.log("MilestonePay deployed to:", address);
  console.log("Save this address — you'll need it for the frontend and the hackathon submission form.");
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
