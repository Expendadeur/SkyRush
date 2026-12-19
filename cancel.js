require('dotenv').config();
const { ethers } = require('ethers');

(async () => {
  const provider = new ethers.JsonRpcProvider(
    'https://polygon-amoy.g.alchemy.com/v2/' + process.env.ALCHEMY_API_KEY
  );
  let key = process.env.DEPLOYER_PRIVATE_KEY.trim();
  if (!key.startsWith('0x')) key = '0x' + key;
  const wallet = new ethers.Wallet(key, provider);

  for (const nonce of [0, 1]) {
    const tx = await wallet.sendTransaction({
      to: wallet.address,
      value: 0,
      nonce,
      gasLimit: 21000,
      gasPrice: ethers.parseUnits('100', 'gwei'),
    });
    console.log('nonce', nonce, 'envoyé :', tx.hash);
    await tx.wait();
    console.log('nonce', nonce, 'confirmé');
  }
})().catch((e) => console.error(e.shortMessage || e.message));