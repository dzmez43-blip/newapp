# ADR 0003 — Firestore for vectors in v1, not pgvector

**Date:** 2026-05-13
**Status:** Accepted

## Context

We need to store embeddings and run similarity search. Options: pgvector
(self-hosted Postgres), Pinecone/Weaviate (managed), or Firestore + on-device
HNSW.

## Decision

For v1: store embeddings in Firestore (sync) and build the actual k-NN index
on-device (HNSW persisted as a Data blob). No external vector DB.

## Consequences

- Zero new infra. One backend (Firebase) to operate.
- k-NN happens on the device, instantly, offline-capable.
- Caps out around ~100k items per user before HNSW build time hurts; we have
  >> 100x headroom for v1's target user.
- Migration plan: when we add server-side "ask your vault" RAG, move to
  pgvector behind Cloud SQL. Designed for that swap from day one
  (`SearchService` is a protocol).
