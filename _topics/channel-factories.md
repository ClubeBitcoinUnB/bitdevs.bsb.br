---
title: "Channel factories e payment pools"
categories: ["Lightning Network", "Layer 2"]
aliases: ["channel factory", "channel factories", "factories", "SuperScalar", "timeout tree", "payment pool", "CoinPool"]
see_also: ["ark", "ln-symmetry", "covenants"]
---

Construções em que vários usuários compartilham um único UTXO e, dentro dele, abrem canais Lightning (channel factories) ou mantêm saldos (payment pools, como o CoinPool), reduzindo o número de transações on-chain. O SuperScalar é uma proposta de factory que funciona sem soft fork, usando árvores de timeout.
