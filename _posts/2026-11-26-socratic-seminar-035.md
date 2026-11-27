---
layout: post
type: socratic
title: "Seminário Socrático 035"
meetup: https://app.evento.so/e/evt_6B6eLg3i4dgxynzv
---

## Avisos

* Entrem nos grupos para ajudar na curadoria dos encontros:
    * [Signal](https://signal.group/#CjQKIPJaUrudcX_kc5-bF7bfxzRPTgrf8ITVcwRbPoHVihBOEhBWjMit5DtRoVGqs_qZl_PW)
* Sigam o Brasília BitDevs:
    * [Twitter](https://twitter.com/BitDevsBSB)
    * Nostr: [npub1gttp04qscpuau2220hpave59dxtjj4put900gxw3y5jje7ugkzcqgml8r4](https://njump.me/npub1gttp04qscpuau2220hpave59dxtjj4put900gxw3y5jje7ugkzcqgml8r4)

* Novos temas podem ser sugeridos nos [issues do GitHub](https://github.com/ClubeBitcoinUnB/bitdevs.bsb.br/issues).
* Respeite a privacidade dos participantes.
* Os meetups nunca são gravados. Queremos todos a vontade para participar e discutir os assuntos programados, de forma anônima se assim o desejarem.
* Jabás:
  * [Livro - 101 Perguntas sobre Bitcoin](https://bitcoin101.site)
  * [Clube Bitcoin UnB](https://x.com/ClubeBitcoinUnB)
  * [Curso de Bitcoin do Edil](https://www.youtube.com/watch?v=gCgdCgyHFqw&list=PLfdR3_dt2rbexb-ohbaLLzAuNAp7Ypt8u)

## Agradecimentos

* Agradecemos à Vinteum por patrocinar as comidas e bebidas.

## Cronograma

### Aquecimento
* [Vinteum Deep Dive: Sharing and Transferring Bitcoin UTXOs Offchain (channels, eltoo, factories, CoinPool, Ark)](https://www.vinteum.org/blog/inside-a-vinteum-deep-dive-sharing-and-transferring-bitcoin-utxos-offchain)
* [Lançamento do livro "Fuzzing: Conceitos e Prática" com Bruno Garcia (Vinteum / Casa21)](https://x.com/Vinteum_org/status/2120945212444848314)
* [Vinteum community at TABConf: field elements in libsecp256k1, network monitoring, DuraShare seed backup, poolless mining](https://x.com/Vinteum_org/status/2109713488931397788)
* [Nut November: Cashu ecosystem month-long hackathon (2nd edition)](https://nutnovember.org/)
* [BTCPay Server hot wallet drain reports and security update guidance](https://x.com/BtcpayServer/status/2117020340815819262)

### Bitcoin L1
* [Draft BIPs for anti-exfil (exfiltration-resistant) signing for hardware devices + PSBT fields](https://groups.google.com/g/bitcoindev/c/cB37_jChkEI/m/3paRGQ_IBgAJ)
    * [Draft BIP anti-exfil](https://github.com/AvilaLabs/anti-exfil/blob/main/spec/bip-anti-exfil.md)
    * [Optech summary](https://bitcoinops.org/en/newsletters/2026/11/13/#draft-bips-for-anti-exfil-signing)
* [Disclosure of three Bitcoin Core vulnerabilities (high/medium severity, fixed in 29.2/30.0)](https://groups.google.com/g/bitcoindev/c/tOLTRSOz87k/m/7eiOFoHIAQAJ)
    * [CVE details and advisories](https://bitcoincore.org/en/security-advisories/)
    * [Optech summary](https://bitcoinops.org/en/newsletters/2026/11/13/#disclosure-of-three-vulnerabilities-in-bitcoin-core)
* [Plan to mine testnet5 genesis block (BIP95) with public pool to prevent pre-mining](https://groups.google.com/g/bitcoindev/c/DmFiHeo-xRw/m/YI3cpl5vAQAJ)
    * [BIP95 updates for easier pool mining](https://github.com/bitcoin/bips/pull/2347)
    * [Optech summary](https://bitcoinops.org/en/newsletters/2026/11/13/#testnet5-genesis-block-to-be-mined)
* [BIP394: rawtr() output script descriptor (no tweak, for describing outputs without internal structure)](https://github.com/bitcoin/bips/pull/2251)
* [Continued discussion of BIP54 Consensus Cleanup soft fork (time-warp, 64-byte tx, sigops)](https://groups.google.com/g/bitcoindev/c/TBBakeBK8_E)
    * [Optech summary](https://bitcoinops.org/en/newsletters/2026/11/06/#continued-discussion-of-bip54)
* [Cross-input signature aggregation BIPs: BIP458 (half-agg), BIP459 (DahLIAS), BIP460 (new witness version 2)](https://github.com/bitcoin/bips/pull/2205)
    * [BIP459: DahLIAS](https://github.com/bitcoin/bips/pull/2210)
    * [BIP460: CISA for Taproot key path spends](https://github.com/bitcoin/bips/pull/2212)
    * [Optech summary](https://bitcoinops.org/en/newsletters/2026/11/06/#bips-2205)
* [Degraded compact block reconstruction explained (rune mint chains / P2A replacements)](https://delvingbitcoin.org/t/stats-on-compact-block-reconstructions/1052/63)
    * [Optech summary](https://bitcoinops.org/en/newsletters/2026/11/13/#continued-discussion-of-compact-block-reconstruction-stats)
* [TCP hole punching for home nodes behind NATs (addr v2 coordination)](https://delvingbitcoin.org/t/tcp-hole-punching-for-bitcoin-nodes-behind-home-nats/2497/18)
    * [Optech summary](https://bitcoinops.org/en/newsletters/2026/11/06/#continued-discussion-of-tcp-hole-punching-for-home-nodes)
* [BIP333: BIP324 one-byte message type ID alias assignment](https://github.com/bitcoin/bips/pull/2301)

### Lightning e L2
* [Core Lightning 26.06.10 security release (dual funding, splicing, HTLC resolution, runes/commando)](https://github.com/ElementsProject/lightning/releases/tag/v26.06.10)
    * [Optech summary](https://bitcoinops.org/en/newsletters/2026/11/06/#core-lightning-26-06-10)
* [LNbits 1.7.0 urgent security update after November 8 attacks draining funds](https://news.lnbits.com/news/lnbits-1-7-0-security-update)
    * [GitHub release](https://github.com/lnbits/lnbits/releases/tag/v1.7.0)
* [Lightning Labs Wavelength: AI agents buy/receive/hodl Bitcoin autonomously over Lightning](https://lightning.engineering/posts/2026-10-23-wavelength-mainnet-launch/)
* [BIP draft for standardized co-signer spending policies (covenant emulation)](https://delvingbitcoin.org/t/bip-draft-co-signer-spending-policies/2955)
* [Fedimint Lightning Gateway experimenting with Bark (Ark)](https://x.com/EricSirion/status/2115903835621171395)
* [LDK security releases and LND maintenance updates](https://github.com/lightningdevkit/rust-lightning/releases/tag/v0.2.8)
    * [LDK v0.1.14](https://github.com/lightningdevkit/rust-lightning/releases/tag/v0.1.14)
    * [LND v0.21.8-beta](https://github.com/lightningnetwork/lnd/releases/tag/v0.21.8-beta)
    * [Optech summary](https://bitcoinops.org/en/newsletters/2026/11/13/#releases-and-release-candidates)

### Criptografia e Segurança
* [Bitcoin Core security advisories: TRUC sibling eviction during reorg, Tor whitelist permissions, compact block stall via witness malleation](https://bitcoincore.org/en/security-advisories/)
* [Critical Linux kernel flaw (CVE-2026-98432) affecting Lightning nodes; LND disables MPTCP listeners by default](https://github.com/lightningnetwork/lnd/pull/11456)
    * [Go security advisory on mitigating CVE-2026-98432 (oss-security)](https://www.openwall.com/lists/oss-security/2026/10/30/1)
    * [LND v0.21.6-beta security release](https://github.com/lightningnetwork/lnd/releases/tag/v0.21.6-beta)
* [Post-quantum transition proposals: QSAVE (no-burn for unmigrated coins), BIP drafts for ML-DSA etc.](https://groups.google.com/g/bitcoindev/c/5G38b3JL9fA)
    * [Optech summary](https://bitcoinops.org/en/newsletters/2026/11/06/#qsave-for-unmigrated-coins)
* [Anti-exfiltration signing standardization (prevents compromised hardware leaking seed via nonce)](https://github.com/AvilaLabs/anti-exfil)
* [Ledger supply-chain hardware implant discussion (from recent BitDevs topic curation)](https://www.ledger.com/blog-response-hardware-implant-attack)
* [Fuzzing practices for Bitcoin Core security (Bruno Garcia book launch)](https://x.com/Vinteum_org/status/2120945212444848314)
