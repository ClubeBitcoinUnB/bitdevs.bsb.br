---
title: "Resistência quântica"
categories: ["Criptografia", "Consenso e soft forks"]
aliases: ["quantum", "quântica", "quântico", "PQC", "P2QRH", "BIP 360", "SPHINCS", "SLH-DSA", "SHRINCS", "Lamport", "hash based signature", "lattice", "cryptographic agility", "algorithm agility", "bunker mode", "PQLN", "quantum vulnerability", "quantum vulnerabilities", "vulnerabilidade quântica", "qubit", "BIP 361"]
see_also: ["schnorr", "taproot", "great-script-restoration"]
---

Um computador quântico grande o suficiente poderia usar o algoritmo de Shor para derivar chaves privadas a partir de chaves públicas de curva elíptica, quebrando as assinaturas ECDSA e Schnorr usadas no Bitcoin.

As discussões incluem quais moedas ficariam expostas (como saídas P2PK e P2TR, que revelam a chave pública), novos tipos de saída como o P2QRH (BIP360), esquemas de assinatura pós-quânticos (SPHINCS+/SLH-DSA, SHRINCS e outras assinaturas baseadas em hash) e o que fazer com moedas que não migrarem a tempo.
