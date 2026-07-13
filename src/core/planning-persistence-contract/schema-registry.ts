import type { AnySchemaObject } from "ajv";
import { PLANNING_SCHEMAS } from "../planning-contract/schema-registry";
import common from "./schemas/persistence-common.schema.json";
import fixture from "./schemas/persistence-fixture.schema.json";
import head from "./schemas/persistence-head.schema.json";
import index from "./schemas/persistence-index.schema.json";
import metadata from "./schemas/persistence-metadata.schema.json";

export const PLANNING_PERSISTENCE_SCHEMAS = [
  ...PLANNING_SCHEMAS,
  common,
  head,
  metadata,
  index,
  fixture,
] as AnySchemaObject[];

export const PLANNING_PERSISTENCE_SCHEMA_IDS = {
  head: head.$id,
  metadata: metadata.$id,
  index: index.$id,
  fixture: fixture.$id,
} as const;

export type PlanningPersistenceSchemaName = keyof typeof PLANNING_PERSISTENCE_SCHEMA_IDS;
