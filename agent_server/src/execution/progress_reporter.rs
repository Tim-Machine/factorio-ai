// Progress reporting - minimal, focused status messages
//
// Story 4.5-6: Only reports on validation errors, execution errors, and final
// completion status. No per-action progress updates.

use crate::execution::action_queue::ExecutionResult;
use crate::execution::plan_validator::ValidationResult;
use serde::{Deserialize, Serialize};
use tracing::{error, info};

/// The three types of reports that the progress reporter generates
#[derive(Debug, Clone, Serialize, Deserialize)]
pub enum ProgressReport {
    ValidationFailed(ValidationFailedReport),
    ExecutionError(ExecutionErrorReport),
    FinalSuccess(FinalSuccessReport),
}

/// Report when plan validation fails before execution
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ValidationFailedReport {
    pub plan_description: String,
    pub error_count: usize,
    pub error_summary: String,
}

impl ValidationFailedReport {
    pub fn new(plan_description: String, validation_result: &ValidationResult) -> Self {
        let error_summary = validation_result
            .errors
            .iter()
            .map(|e| {
                if let Some(seq) = e.action_sequence {
                    format!("  Step {}: {}", seq + 1, e.message)
                } else {
                    format!("  {}", e.message)
                }
            })
            .collect::<Vec<_>>()
            .join("\n");

        Self {
            plan_description,
            error_count: validation_result.errors.len(),
            error_summary,
        }
    }

    pub fn format_console(&self) -> String {
        format!(
            "VALIDATION FAILED: {} ({} error(s))\n{}",
            self.plan_description, self.error_count, self.error_summary
        )
    }
}

/// Report when plan execution fails at a critical action
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ExecutionErrorReport {
    pub title: String,
    pub completed: usize,
    pub total: usize,
    pub failed_action: String,
    pub error: String,
    pub remaining_count: usize,
    pub duration_ms: u64,
}

impl ExecutionErrorReport {
    pub fn from_result(result: &ExecutionResult) -> Self {
        let (failed_action, error_msg) = result
            .failed_action
            .as_ref()
            .map(|f| (f.action.clone(), f.error.clone()))
            .unwrap_or_else(|| ("unknown".to_string(), "unknown error".to_string()));

        Self {
            title: result.title.clone(),
            completed: result.completed,
            total: result.total_actions,
            failed_action,
            error: error_msg,
            remaining_count: result.remaining_actions.len(),
            duration_ms: result.duration_ms,
        }
    }

    pub fn format_console(&self) -> String {
        format!(
            "EXECUTION FAILED: {}\n  Completed: {}/{} actions\n  Failed: {} - {}\n  Remaining: {} actions not executed\n  Duration: {}ms",
            self.title,
            self.completed,
            self.total,
            self.failed_action,
            self.error,
            self.remaining_count,
            self.duration_ms
        )
    }
}

/// Report when plan execution completes successfully
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct FinalSuccessReport {
    pub title: String,
    pub completed: usize,
    pub skipped_failures: usize,
    pub duration_ms: u64,
    pub actions_per_second: f64,
}

impl FinalSuccessReport {
    pub fn from_result(result: &ExecutionResult) -> Self {
        let actions_per_second = if result.duration_ms > 0 {
            (result.completed as f64) / (result.duration_ms as f64 / 1000.0)
        } else {
            0.0
        };

        Self {
            title: result.title.clone(),
            completed: result.completed,
            skipped_failures: result.skipped_failures,
            duration_ms: result.duration_ms,
            actions_per_second,
        }
    }

    pub fn format_console(&self) -> String {
        let mut output = format!(
            "COMPLETED: {}\n  Actions: {} completed in {}ms ({:.1} actions/sec)",
            self.title, self.completed, self.duration_ms, self.actions_per_second
        );

        if self.skipped_failures > 0 {
            output.push_str(&format!(
                "\n  Skipped: {} non-critical action(s) failed",
                self.skipped_failures
            ));
        }

        output
    }
}

/// Progress reporter that only emits reports for the 3 key scenarios
pub struct ProgressReporter {
    reports: Vec<ProgressReport>,
}

impl ProgressReporter {
    pub fn new() -> Self {
        Self {
            reports: Vec::new(),
        }
    }

    /// Report validation failure
    pub fn report_validation_failed(
        &mut self,
        plan_description: &str,
        validation_result: &ValidationResult,
    ) -> ProgressReport {
        let report = ValidationFailedReport::new(
            plan_description.to_string(),
            validation_result,
        );
        let console = report.format_console();
        error!("{}", console);

        let progress_report = ProgressReport::ValidationFailed(report);
        self.reports.push(progress_report.clone());
        progress_report
    }

    /// Report execution error
    pub fn report_execution_error(&mut self, result: &ExecutionResult) -> ProgressReport {
        let report = ExecutionErrorReport::from_result(result);
        let console = report.format_console();
        error!("{}", console);

        let progress_report = ProgressReport::ExecutionError(report);
        self.reports.push(progress_report.clone());
        progress_report
    }

    /// Report successful completion
    pub fn report_success(&mut self, result: &ExecutionResult) -> ProgressReport {
        let report = FinalSuccessReport::from_result(result);
        let console = report.format_console();
        info!("{}", console);

        let progress_report = ProgressReport::FinalSuccess(report);
        self.reports.push(progress_report.clone());
        progress_report
    }

}

impl Default for ProgressReporter {
    fn default() -> Self {
        Self::new()
    }
}

#[cfg(test)]
impl ProgressReporter {
    /// Test helper: access report history for assertions
    pub fn get_reports(&self) -> &[ProgressReport] {
        &self.reports
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::execution::action_queue::*;
    use crate::execution::plan_validator::{ValidationError, ValidationErrorType};
    use chrono::Utc;

    #[test]
    fn test_validation_failed_report() {
        let mut reporter = ProgressReporter::new();

        let mut validation_result = ValidationResult::success();
        validation_result.add_error(ValidationError {
            action_sequence: Some(0),
            error_type: ValidationErrorType::MissingParameter,
            message: "Missing required param 'x'".to_string(),
            suggestion: Some("Add x coordinate".to_string()),
        });

        let report = reporter.report_validation_failed("Test plan", &validation_result);
        if let ProgressReport::ValidationFailed(r) = report {
            assert_eq!(r.plan_description, "Test plan");
            assert_eq!(r.error_count, 1);
            assert!(r.format_console().contains("VALIDATION FAILED"));
        } else {
            panic!("Expected ValidationFailed report");
        }
    }

    #[test]
    fn test_execution_error_report() {
        let mut reporter = ProgressReporter::new();

        let plan = ActionPlan::new("Test plan".to_string(), vec![]);
        let failed = FailedAction {
            sequence: 2,
            action: "place_entity".to_string(),
            params: serde_json::json!({}),
            error: "Position blocked".to_string(),
            game_state_at_failure: GameStateSnapshot {
                player_position: Position { x: 0.0, y: 0.0 },
                player_inventory_summary: vec![],
            },
        };
        let result = ExecutionResult::failure(&plan, failed, 2, 0, vec![], 1000, Utc::now());

        let report = reporter.report_execution_error(&result);
        if let ProgressReport::ExecutionError(r) = report {
            assert!(r.format_console().contains("EXECUTION FAILED"));
            assert!(r.format_console().contains("place_entity"));
        } else {
            panic!("Expected ExecutionError report");
        }
    }

    #[test]
    fn test_success_report() {
        let mut reporter = ProgressReporter::new();

        let plan = ActionPlan::new("Test plan".to_string(), vec![]);
        let result = ExecutionResult::success(&plan, 10, 1, 2000, Utc::now());

        let report = reporter.report_success(&result);
        if let ProgressReport::FinalSuccess(r) = report {
            assert_eq!(r.completed, 10);
            assert_eq!(r.skipped_failures, 1);
            let console = r.format_console();
            assert!(console.contains("COMPLETED"));
            assert!(console.contains("non-critical"));
        } else {
            panic!("Expected FinalSuccess report");
        }
    }

    #[test]
    fn test_reporter_tracks_history() {
        let mut reporter = ProgressReporter::new();
        let plan = ActionPlan::new("Test".to_string(), vec![]);
        let result = ExecutionResult::success(&plan, 5, 0, 1000, Utc::now());

        reporter.report_success(&result);
        reporter.report_success(&result);

        assert_eq!(reporter.get_reports().len(), 2);
    }
}
