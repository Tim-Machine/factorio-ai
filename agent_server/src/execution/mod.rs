// Execution module - Action queue system for optimized batch execution
//
// Phase 4.5: Enables the LLM to generate multi-step action plans that execute
// without additional LLM round-trips, dramatically reducing API costs and latency.
//
// Many public items here are library API used by tests and future consumers
// (e.g. stories 4.5-8, 4.5-9) but not yet called from the binary entry point.

pub mod action_queue;
pub mod queue_executor;
pub mod plan_validator;
pub mod error_handler;
pub mod progress_reporter;
