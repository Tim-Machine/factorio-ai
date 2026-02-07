// Metrics collection for agent performance monitoring

use std::time::{Duration, Instant};
use chrono::{DateTime, Utc};

#[derive(Debug, Clone)]
pub struct DecisionMetrics {
    pub timestamp: DateTime<Utc>,
    pub decision_duration: Duration,
    pub context_tokens: usize,
    pub response_tokens: usize,
    pub total_tokens: usize,
    pub tool_calls: usize,
    pub success: bool,
    pub error: Option<String>,
}

impl DecisionMetrics {
    pub fn new() -> Self {
        Self {
            timestamp: Utc::now(),
            decision_duration: Duration::from_secs(0),
            context_tokens: 0,
            response_tokens: 0,
            total_tokens: 0,
            tool_calls: 0,
            success: true,
            error: None,
        }
    }

    /// Estimate cost in USD based on Grok pricing (xAI)
    /// Grok 4.1 Fast: $0.20 per MTok input, $0.50 per MTok output
    pub fn estimate_cost(&self) -> f64 {
        let input_cost = (self.context_tokens as f64 / 1_000_000.0) * 0.20;
        let output_cost = (self.response_tokens as f64 / 1_000_000.0) * 0.50;
        input_cost + output_cost
    }
}

impl Default for DecisionMetrics {
    fn default() -> Self {
        Self::new()
    }
}

pub struct MetricsCollector {
    decisions: Vec<DecisionMetrics>,
    start_time: Instant,
}

impl MetricsCollector {
    pub fn new() -> Self {
        Self {
            decisions: Vec::new(),
            start_time: Instant::now(),
        }
    }

    pub fn record(&mut self, metrics: DecisionMetrics) {
        self.decisions.push(metrics);
    }

    pub fn total_decisions(&self) -> usize {
        self.decisions.len()
    }

    pub fn successful_decisions(&self) -> usize {
        self.decisions.iter().filter(|m| m.success).count()
    }

    pub fn failed_decisions(&self) -> usize {
        self.decisions.iter().filter(|m| !m.success).count()
    }

    pub fn average_duration(&self) -> Duration {
        if self.decisions.is_empty() {
            return Duration::from_secs(0);
        }

        let total: Duration = self.decisions.iter().map(|m| m.decision_duration).sum();
        total / self.decisions.len() as u32
    }

    pub fn total_tokens(&self) -> usize {
        self.decisions.iter().map(|m| m.total_tokens).sum()
    }

    pub fn total_cost(&self) -> f64 {
        self.decisions.iter().map(|m| m.estimate_cost()).sum()
    }

    pub fn decisions_per_minute(&self) -> f64 {
        let elapsed = self.start_time.elapsed().as_secs_f64() / 60.0;
        if elapsed > 0.0 {
            self.decisions.len() as f64 / elapsed
        } else {
            0.0
        }
    }

    pub fn summary(&self) -> String {
        let last_decision_str = self.decisions.last()
            .map(|m| m.timestamp.format("%Y-%m-%d %H:%M:%S UTC").to_string())
            .unwrap_or_else(|| "N/A".to_string());

        format!(
            "Metrics Summary:\n\
             - Total decisions: {}\n\
             - Successful: {}\n\
             - Failed: {}\n\
             - Average duration: {:.2}s\n\
             - Total tokens: {}\n\
             - Estimated cost: ${:.4}\n\
             - Decisions/min: {:.2}\n\
             - Last decision at: {}",
            self.total_decisions(),
            self.successful_decisions(),
            self.failed_decisions(),
            self.average_duration().as_secs_f64(),
            self.total_tokens(),
            self.total_cost(),
            self.decisions_per_minute(),
            last_decision_str
        )
    }
}

impl Default for MetricsCollector {
    fn default() -> Self {
        Self::new()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_metrics_cost_calculation() {
        let mut metrics = DecisionMetrics::new();
        metrics.context_tokens = 1000;
        metrics.response_tokens = 500;

        let cost = metrics.estimate_cost();
        // (1000/1M * 0.20) + (500/1M * 0.50) = 0.0002 + 0.00025 = 0.00045
        assert!((cost - 0.00045).abs() < 0.00001);
    }

    #[test]
    fn test_collector_summary() {
        let mut collector = MetricsCollector::new();

        let mut metrics = DecisionMetrics::new();
        metrics.decision_duration = Duration::from_secs(2);
        metrics.success = true;
        metrics.total_tokens = 1500;

        collector.record(metrics);

        assert_eq!(collector.total_decisions(), 1);
        assert_eq!(collector.successful_decisions(), 1);
        assert_eq!(collector.failed_decisions(), 0);
    }
}
