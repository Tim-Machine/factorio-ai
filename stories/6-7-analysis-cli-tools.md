# Story 6-7: Analysis CLI Tools

## Overview
Build command-line tools for querying metrics, comparing runs, and exporting evaluation data.

**Phase**: 6 - Evaluation & Observation System
**Estimated Effort**: 6 hours
**Depends On**: 6-6 (TensorBoard Integration)
**Blocks**: 6-8 (Baseline Recording)

---

## Description

Create CLI tools for analyzing agent performance data: query metrics for specific runs, compare multiple runs side-by-side, export data to CSV/JSON for external analysis, and generate summary reports. Enable quick performance analysis without requiring GUI tools.

### Why This Matters
- Quick command-line analysis during development
- Automated reporting in CI/CD pipelines
- Data export for external tools (Excel, Python, R)
- Scriptable analysis workflows
- Foundation for regression detection

---

## Tasks

### Core CLI Framework
- [ ] Create `eval-cli` binary crate
- [ ] Add clap for argument parsing
- [ ] Implement database connection handling
- [ ] Add output formatting (table, JSON, CSV)

### Query Command
- [ ] `query metrics <run-id>` - Show run metrics
- [ ] `query decisions <run-id>` - Show decision history
- [ ] `query milestones <run-id>` - Show milestone timeline
- [ ] `query scores <run-id>` - Show dimension scores
- [ ] Add filtering and pagination

### Compare Command
- [ ] `compare runs <run-id1> <run-id2>` - Compare two runs
- [ ] `compare versions <v1> <v2>` - Compare agent versions
- [ ] Show improvement/regression percentages
- [ ] Generate comparison table
- [ ] Highlight significant differences

### Export Command
- [ ] `export metrics <run-id> --format csv` - Export to CSV
- [ ] `export metrics <run-id> --format json` - Export to JSON
- [ ] `export all --since <date>` - Bulk export
- [ ] Support filtering by metric type

### Report Command
- [ ] `report summary <run-id>` - Generate summary report
- [ ] `report comparison <run-ids...>` - Multi-run comparison report
- [ ] Output as Markdown or HTML
- [ ] Include charts and visualizations

### List Command
- [ ] `list runs` - List all runs
- [ ] `list runs --version <v>` - Filter by agent version
- [ ] `list runs --since <date>` - Recent runs
- [ ] `list runs --status completed` - Filter by status

### Testing
- [ ] Unit tests for each command
- [ ] Integration tests with test database
- [ ] Test output formatting
- [ ] Test error handling

---

## Acceptance Criteria

### Must Have
- ✅ All 6 command categories implemented
- ✅ Query metrics from database
- ✅ Compare two runs side-by-side
- ✅ Export to CSV and JSON
- ✅ Clean, readable output
- ✅ Handle errors gracefully

### Should Have
- ✅ Filtering and pagination
- ✅ Multiple output formats (table, JSON, CSV)
- ✅ Color-coded output for terminal
- ✅ Progress indicators for long operations

### Nice to Have
- ✅ Interactive mode (prompts for inputs)
- ✅ Shell completion scripts
- ✅ Config file support
- ✅ Visualization generation (ASCII charts)

---

## Success Criteria

**Functional**:
- All commands work correctly
- Output is accurate and complete
- Exports match database data
- Comparisons show correct deltas

**Quality**:
- Clean, intuitive CLI interface
- Good error messages
- Well-documented (--help)
- Easy to use

**Performance**:
- Queries complete in < 5 seconds
- Exports handle large datasets
- Responsive user experience

---

## Implementation Guide

### CLI Structure

`eval-cli/Cargo.toml`:

```toml
[package]
name = "eval-cli"
version = "0.1.0"
edition = "2021"

[[bin]]
name = "eval-cli"
path = "src/main.rs"

[dependencies]
clap = { version = "4.4", features = ["derive"] }
tokio = { version = "1.35", features = ["full"] }
tokio-postgres = { version = "0.7", features = ["with-chrono-0_4", "with-uuid-1", "with-serde_json-1"] }
uuid = { version = "1.6", features = ["v4", "serde"] }
chrono = { version = "0.4", features = ["serde"] }
serde = { version = "1.0", features = ["derive"] }
serde_json = "1.0"
csv = "1.3"
anyhow = "1.0"
comfy-table = "7.1"  # For pretty tables
colored = "2.1"  # For colored output
```

### Main CLI Entry Point

`eval-cli/src/main.rs`:

```rust
use clap::{Parser, Subcommand};

mod commands;
mod database;
mod formatting;

#[derive(Parser)]
#[command(name = "eval-cli")]
#[command(about = "Factorio AI Evaluation CLI", long_about = None)]
struct Cli {
    #[command(subcommand)]
    command: Commands,

    #[arg(long, default_value = "postgresql://factorio_agent:factorio_dev@localhost:5432/factorio_evals")]
    database_url: String,
}

#[derive(Subcommand)]
enum Commands {
    /// Query metrics and data
    Query {
        #[command(subcommand)]
        query_type: QueryCommands,
    },
    /// Compare runs
    Compare {
        #[command(subcommand)]
        compare_type: CompareCommands,
    },
    /// Export data
    Export {
        #[command(subcommand)]
        export_type: ExportCommands,
    },
    /// Generate reports
    Report {
        #[command(subcommand)]
        report_type: ReportCommands,
    },
    /// List runs
    List {
        #[command(subcommand)]
        list_type: ListCommands,
    },
}

#[derive(Subcommand)]
enum QueryCommands {
    /// Show run metrics
    Metrics {
        run_id: String,
    },
    /// Show decision history
    Decisions {
        run_id: String,
        #[arg(short, long, default_value = "10")]
        limit: usize,
    },
    /// Show milestone timeline
    Milestones {
        run_id: String,
    },
    /// Show dimension scores
    Scores {
        run_id: String,
    },
}

#[derive(Subcommand)]
enum CompareCommands {
    /// Compare two runs
    Runs {
        run_id1: String,
        run_id2: String,
    },
    /// Compare agent versions
    Versions {
        version1: String,
        version2: String,
    },
}

#[derive(Subcommand)]
enum ExportCommands {
    /// Export metrics
    Metrics {
        run_id: String,
        #[arg(short, long, default_value = "csv")]
        format: String,
        #[arg(short, long)]
        output: Option<String>,
    },
    /// Export all data
    All {
        #[arg(long)]
        since: Option<String>,
        #[arg(short, long, default_value = "json")]
        format: String,
        #[arg(short, long)]
        output: Option<String>,
    },
}

#[derive(Subcommand)]
enum ReportCommands {
    /// Generate summary report
    Summary {
        run_id: String,
        #[arg(short, long, default_value = "markdown")]
        format: String,
    },
    /// Generate comparison report
    Comparison {
        run_ids: Vec<String>,
        #[arg(short, long, default_value = "markdown")]
        format: String,
    },
}

#[derive(Subcommand)]
enum ListCommands {
    /// List all runs
    Runs {
        #[arg(long)]
        version: Option<String>,
        #[arg(long)]
        since: Option<String>,
        #[arg(long)]
        status: Option<String>,
        #[arg(short, long, default_value = "20")]
        limit: usize,
    },
}

#[tokio::main]
async fn main() -> Result<(), anyhow::Error> {
    let cli = Cli::parse();

    // Connect to database
    let db = database::connect(&cli.database_url).await?;

    // Execute command
    match cli.command {
        Commands::Query { query_type } => {
            commands::query::execute(query_type, &db).await?;
        }
        Commands::Compare { compare_type } => {
            commands::compare::execute(compare_type, &db).await?;
        }
        Commands::Export { export_type } => {
            commands::export::execute(export_type, &db).await?;
        }
        Commands::Report { report_type } => {
            commands::report::execute(report_type, &db).await?;
        }
        Commands::List { list_type } => {
            commands::list::execute(list_type, &db).await?;
        }
    }

    Ok(())
}
```

### Query Command

`eval-cli/src/commands/query.rs`:

```rust
use crate::database::Database;
use crate::formatting;
use crate::QueryCommands;
use uuid::Uuid;

pub async fn execute(command: QueryCommands, db: &Database) -> Result<(), anyhow::Error> {
    match command {
        QueryCommands::Metrics { run_id } => query_metrics(&run_id, db).await?,
        QueryCommands::Decisions { run_id, limit } => query_decisions(&run_id, limit, db).await?,
        QueryCommands::Milestones { run_id } => query_milestones(&run_id, db).await?,
        QueryCommands::Scores { run_id } => query_scores(&run_id, db).await?,
    }
    Ok(())
}

async fn query_metrics(run_id_str: &str, db: &Database) -> Result<(), anyhow::Error> {
    let run_id = Uuid::parse_str(run_id_str)?;

    // Query run metadata
    let row = db.query_one(
        "SELECT * FROM agent_runs WHERE run_id = $1",
        &[&run_id]
    ).await?;

    // Display run info
    println!("\n{}", colored::Colorize::bold("Run Metrics"));
    println!("{}", "=".repeat(60));

    let mut table = comfy_table::Table::new();
    table.set_header(vec!["Metric", "Value"]);

    table.add_row(vec!["Run ID", &run_id.to_string()]);
    table.add_row(vec!["Agent Version", row.get::<_, String>("agent_version").as_str()]);
    table.add_row(vec!["Model", row.get::<_, String>("model").as_str()]);
    table.add_row(vec!["Status", row.get::<_, String>("status").as_str()]);
    table.add_row(vec!["Total Decisions", &row.get::<_, i32>("total_decisions").to_string()]);
    table.add_row(vec!["Total Cost (USD)", &format!("${:.4}", row.get::<_, f64>("total_cost_usd"))]);
    table.add_row(vec!["Success Rate", &format!("{:.1}%", row.get::<_, f64>("success_rate") * 100.0)]);

    // Scores
    if let Some(overall) = row.get::<_, Option<f64>>("overall_score") {
        table.add_row(vec!["Overall Score", &format!("{:.1}", overall)]);
        table.add_row(vec!["Efficiency Score", &format!("{:.1}", row.get::<_, Option<f64>>("efficiency_score").unwrap_or(0.0))]);
        table.add_row(vec!["Speed Score", &format!("{:.1}", row.get::<_, Option<f64>>("speed_score").unwrap_or(0.0))]);
        table.add_row(vec!["Reliability Score", &format!("{:.1}", row.get::<_, Option<f64>>("reliability_score").unwrap_or(0.0))]);
        table.add_row(vec!["Cost Score", &format!("{:.1}", row.get::<_, Option<f64>>("cost_score").unwrap_or(0.0))]);
        table.add_row(vec!["Autonomy Score", &format!("{:.1}", row.get::<_, Option<f64>>("autonomy_score").unwrap_or(0.0))]);
    }

    println!("{table}\n");

    Ok(())
}

async fn query_decisions(run_id_str: &str, limit: usize, db: &Database) -> Result<(), anyhow::Error> {
    let run_id = Uuid::parse_str(run_id_str)?;

    let rows = db.query(
        "SELECT time, decision_number, goal_type, success, cost_usd, latency_ms, reasoning
         FROM llm_decisions
         WHERE run_id = $1
         ORDER BY time DESC
         LIMIT $2",
        &[&run_id, &(limit as i64)]
    ).await?;

    println!("\n{}", colored::Colorize::bold(&format!("Recent Decisions (last {})", limit)));
    println!("{}", "=".repeat(100));

    let mut table = comfy_table::Table::new();
    table.set_header(vec!["#", "Time", "Goal", "Success", "Cost", "Latency", "Reasoning"]);

    for row in rows {
        let success = row.get::<_, bool>("success");
        let success_str = if success { "✓".green() } else { "✗".red() };

        table.add_row(vec![
            row.get::<_, i32>("decision_number").to_string(),
            row.get::<_, chrono::DateTime<chrono::Utc>>("time").format("%H:%M:%S").to_string(),
            row.get::<_, Option<String>>("goal_type").unwrap_or_else(|| "N/A".to_string()),
            success_str.to_string(),
            format!("${:.4}", row.get::<_, f64>("cost_usd")),
            format!("{}ms", row.get::<_, i32>("latency_ms")),
            truncate_string(&row.get::<_, Option<String>>("reasoning").unwrap_or_default(), 50),
        ]);
    }

    println!("{table}\n");

    Ok(())
}

async fn query_milestones(run_id_str: &str, db: &Database) -> Result<(), anyhow::Error> {
    let run_id = Uuid::parse_str(run_id_str)?;

    let rows = db.query(
        "SELECT time, milestone_type, milestone_name, milestone_value, duration_seconds
         FROM milestones
         WHERE run_id = $1
         ORDER BY time",
        &[&run_id]
    ).await?;

    println!("\n{}", colored::Colorize::bold("Milestone Timeline"));
    println!("{}", "=".repeat(80));

    let mut table = comfy_table::Table::new();
    table.set_header(vec!["Time", "Type", "Milestone", "Value", "Duration"]);

    for row in rows {
        table.add_row(vec![
            row.get::<_, chrono::DateTime<chrono::Utc>>("time").format("%H:%M:%S").to_string(),
            row.get::<_, String>("milestone_type"),
            row.get::<_, String>("milestone_name"),
            row.get::<_, Option<i64>>("milestone_value").map(|v| v.to_string()).unwrap_or_else(|| "N/A".to_string()),
            row.get::<_, Option<i32>>("duration_seconds").map(|d| format!("{}s", d)).unwrap_or_else(|| "N/A".to_string()),
        ]);
    }

    println!("{table}\n");

    Ok(())
}

async fn query_scores(run_id_str: &str, db: &Database) -> Result<(), anyhow::Error> {
    let run_id = Uuid::parse_str(run_id_str)?;

    let row = db.query_one(
        "SELECT efficiency_score, speed_score, reliability_score, cost_score, autonomy_score, overall_score
         FROM agent_runs WHERE run_id = $1",
        &[&run_id]
    ).await?;

    println!("\n{}", colored::Colorize::bold("Multi-Dimensional Scores"));
    println!("{}", "=".repeat(60));

    let scores = vec![
        ("Efficiency", row.get::<_, Option<f64>>("efficiency_score").unwrap_or(0.0)),
        ("Speed", row.get::<_, Option<f64>>("speed_score").unwrap_or(0.0)),
        ("Reliability", row.get::<_, Option<f64>>("reliability_score").unwrap_or(0.0)),
        ("Cost", row.get::<_, Option<f64>>("cost_score").unwrap_or(0.0)),
        ("Autonomy", row.get::<_, Option<f64>>("autonomy_score").unwrap_or(0.0)),
    ];

    for (name, score) in &scores {
        let bar = generate_bar_chart(*score, 50);
        println!("{:12} {:6.1}  {}", name, score, bar);
    }

    println!("\n{:12} {:6.1}", "Overall", row.get::<_, Option<f64>>("overall_score").unwrap_or(0.0));
    println!();

    Ok(())
}

fn generate_bar_chart(value: f64, width: usize) -> String {
    let filled = ((value / 100.0) * width as f64) as usize;
    let empty = width - filled;
    format!("[{}{}]", "█".repeat(filled), "░".repeat(empty))
}

fn truncate_string(s: &str, max_len: usize) -> String {
    if s.len() <= max_len {
        s.to_string()
    } else {
        format!("{}...", &s[..max_len - 3])
    }
}
```

### Compare Command

`eval-cli/src/commands/compare.rs`:

```rust
use crate::database::Database;
use crate::CompareCommands;
use uuid::Uuid;
use colored::Colorize;

pub async fn execute(command: CompareCommands, db: &Database) -> Result<(), anyhow::Error> {
    match command {
        CompareCommands::Runs { run_id1, run_id2 } => compare_runs(&run_id1, &run_id2, db).await?,
        CompareCommands::Versions { version1, version2 } => compare_versions(&version1, &version2, db).await?,
    }
    Ok(())
}

async fn compare_runs(run_id1_str: &str, run_id2_str: &str, db: &Database) -> Result<(), anyhow::Error> {
    let run_id1 = Uuid::parse_str(run_id1_str)?;
    let run_id2 = Uuid::parse_str(run_id2_str)?;

    // Query both runs
    let row1 = db.query_one("SELECT * FROM agent_runs WHERE run_id = $1", &[&run_id1]).await?;
    let row2 = db.query_one("SELECT * FROM agent_runs WHERE run_id = $1", &[&run_id2]).await?;

    println!("\n{}", "Run Comparison".bold());
    println!("{}", "=".repeat(80));

    let mut table = comfy_table::Table::new();
    table.set_header(vec!["Metric", "Run 1", "Run 2", "Delta"]);

    // Compare scores
    let metrics = vec![
        ("Overall Score", "overall_score"),
        ("Efficiency", "efficiency_score"),
        ("Speed", "speed_score"),
        ("Reliability", "reliability_score"),
        ("Cost", "cost_score"),
        ("Autonomy", "autonomy_score"),
    ];

    for (name, column) in metrics {
        let val1 = row1.get::<_, Option<f64>>(column).unwrap_or(0.0);
        let val2 = row2.get::<_, Option<f64>>(column).unwrap_or(0.0);
        let delta = val2 - val1;
        let delta_str = format_delta(delta);

        table.add_row(vec![
            name.to_string(),
            format!("{:.1}", val1),
            format!("{:.1}", val2),
            delta_str,
        ]);
    }

    // Compare costs
    let cost1 = row1.get::<_, Option<f64>>("total_cost_usd").unwrap_or(0.0);
    let cost2 = row2.get::<_, Option<f64>>("total_cost_usd").unwrap_or(0.0);
    let cost_delta = cost2 - cost1;
    table.add_row(vec![
        "Total Cost".to_string(),
        format!("${:.4}", cost1),
        format!("${:.4}", cost2),
        format_delta(cost_delta),
    ]);

    // Compare decisions
    let dec1 = row1.get::<_, Option<i32>>("total_decisions").unwrap_or(0);
    let dec2 = row2.get::<_, Option<i32>>("total_decisions").unwrap_or(0);
    table.add_row(vec![
        "Total Decisions".to_string(),
        dec1.to_string(),
        dec2.to_string(),
        (dec2 - dec1).to_string(),
    ]);

    println!("{table}\n");

    Ok(())
}

async fn compare_versions(version1: &str, version2: &str, db: &Database) -> Result<(), anyhow::Error> {
    // Query average scores for each version
    let row1 = db.query_one(
        "SELECT
            AVG(overall_score) as avg_overall,
            AVG(efficiency_score) as avg_efficiency,
            AVG(speed_score) as avg_speed,
            AVG(reliability_score) as avg_reliability,
            AVG(cost_score) as avg_cost,
            AVG(autonomy_score) as avg_autonomy,
            COUNT(*) as run_count
         FROM agent_runs
         WHERE agent_version = $1 AND status = 'completed'",
        &[&version1]
    ).await?;

    let row2 = db.query_one(
        "SELECT
            AVG(overall_score) as avg_overall,
            AVG(efficiency_score) as avg_efficiency,
            AVG(speed_score) as avg_speed,
            AVG(reliability_score) as avg_reliability,
            AVG(cost_score) as avg_cost,
            AVG(autonomy_score) as avg_autonomy,
            COUNT(*) as run_count
         FROM agent_runs
         WHERE agent_version = $2 AND status = 'completed'",
        &[&version2]
    ).await?;

    println!("\n{}", format!("Version Comparison: {} vs {}", version1, version2).bold());
    println!("{}", "=".repeat(80));

    let count1 = row1.get::<_, i64>("run_count");
    let count2 = row2.get::<_, i64>("run_count");
    println!("Sample size: {} runs vs {} runs\n", count1, count2);

    let mut table = comfy_table::Table::new();
    table.set_header(vec!["Dimension", version1, version2, "Improvement"]);

    let metrics = vec![
        ("Overall", "avg_overall"),
        ("Efficiency", "avg_efficiency"),
        ("Speed", "avg_speed"),
        ("Reliability", "avg_reliability"),
        ("Cost", "avg_cost"),
        ("Autonomy", "avg_autonomy"),
    ];

    for (name, column) in metrics {
        let val1 = row1.get::<_, Option<f64>>(column).unwrap_or(0.0);
        let val2 = row2.get::<_, Option<f64>>(column).unwrap_or(0.0);
        let improvement = ((val2 - val1) / val1 * 100.0);

        table.add_row(vec![
            name.to_string(),
            format!("{:.1}", val1),
            format!("{:.1}", val2),
            format_percentage(improvement),
        ]);
    }

    println!("{table}\n");

    Ok(())
}

fn format_delta(delta: f64) -> String {
    if delta > 0.0 {
        format!("+{:.1}", delta).green().to_string()
    } else if delta < 0.0 {
        format!("{:.1}", delta).red().to_string()
    } else {
        "0.0".to_string()
    }
}

fn format_percentage(pct: f64) -> String {
    if pct > 0.0 {
        format!("+{:.1}%", pct).green().to_string()
    } else if pct < 0.0 {
        format!("{:.1}%", pct).red().to_string()
    } else {
        "0.0%".to_string()
    }
}
```

### Export Command

`eval-cli/src/commands/export.rs`:

```rust
use crate::database::Database;
use crate::ExportCommands;
use uuid::Uuid;
use std::fs::File;

pub async fn execute(command: ExportCommands, db: &Database) -> Result<(), anyhow::Error> {
    match command {
        ExportCommands::Metrics { run_id, format, output } => {
            export_metrics(&run_id, &format, output.as_deref(), db).await?
        }
        ExportCommands::All { since, format, output } => {
            export_all(since.as_deref(), &format, output.as_deref(), db).await?
        }
    }
    Ok(())
}

async fn export_metrics(
    run_id_str: &str,
    format: &str,
    output: Option<&str>,
    db: &Database,
) -> Result<(), anyhow::Error> {
    let run_id = Uuid::parse_str(run_id_str)?;

    // Query all metrics
    let decisions = db.query(
        "SELECT * FROM llm_decisions WHERE run_id = $1 ORDER BY time",
        &[&run_id]
    ).await?;

    let output_path = output.unwrap_or("export.csv");

    match format {
        "csv" => {
            let file = File::create(output_path)?;
            let mut writer = csv::Writer::from_writer(file);

            // Write headers
            writer.write_record(&[
                "time", "decision_number", "goal_type", "model",
                "prompt_tokens", "completion_tokens", "cost_usd",
                "latency_ms", "success",
            ])?;

            // Write data
            for row in decisions {
                writer.write_record(&[
                    row.get::<_, chrono::DateTime<chrono::Utc>>("time").to_string(),
                    row.get::<_, i32>("decision_number").to_string(),
                    row.get::<_, Option<String>>("goal_type").unwrap_or_default(),
                    row.get::<_, String>("model"),
                    row.get::<_, i32>("prompt_tokens").to_string(),
                    row.get::<_, i32>("completion_tokens").to_string(),
                    row.get::<_, f64>("cost_usd").to_string(),
                    row.get::<_, i32>("latency_ms").to_string(),
                    row.get::<_, bool>("success").to_string(),
                ])?;
            }

            writer.flush()?;
        }
        "json" => {
            let mut records = vec![];
            for row in decisions {
                let record = serde_json::json!({
                    "time": row.get::<_, chrono::DateTime<chrono::Utc>>("time"),
                    "decision_number": row.get::<_, i32>("decision_number"),
                    "goal_type": row.get::<_, Option<String>>("goal_type"),
                    "model": row.get::<_, String>("model"),
                    "prompt_tokens": row.get::<_, i32>("prompt_tokens"),
                    "completion_tokens": row.get::<_, i32>("completion_tokens"),
                    "cost_usd": row.get::<_, f64>("cost_usd"),
                    "latency_ms": row.get::<_, i32>("latency_ms"),
                    "success": row.get::<_, bool>("success"),
                });
                records.push(record);
            }

            let file = File::create(output_path)?;
            serde_json::to_writer_pretty(file, &records)?;
        }
        _ => anyhow::bail!("Unsupported format: {}", format),
    }

    println!("✓ Exported {} decisions to {}", decisions.len(), output_path);

    Ok(())
}

async fn export_all(
    since: Option<&str>,
    format: &str,
    output: Option<&str>,
    db: &Database,
) -> Result<(), anyhow::Error> {
    // TODO: Implement bulk export
    println!("Exporting all data (format: {})...", format);
    Ok(())
}
```

### List Command

`eval-cli/src/commands/list.rs`:

```rust
use crate::database::Database;
use crate::ListCommands;

pub async fn execute(command: ListCommands, db: &Database) -> Result<(), anyhow::Error> {
    match command {
        ListCommands::Runs { version, since, status, limit } => {
            list_runs(version.as_deref(), since.as_deref(), status.as_deref(), limit, db).await?
        }
    }
    Ok(())
}

async fn list_runs(
    version: Option<&str>,
    since: Option<&str>,
    status: Option<&str>,
    limit: usize,
    db: &Database,
) -> Result<(), anyhow::Error> {
    let mut query = String::from("SELECT * FROM agent_runs WHERE 1=1");
    let mut params: Vec<String> = vec![];

    if let Some(v) = version {
        params.push(v.to_string());
        query.push_str(&format!(" AND agent_version = ${}", params.len()));
    }

    if let Some(s) = status {
        params.push(s.to_string());
        query.push_str(&format!(" AND status = ${}", params.len()));
    }

    query.push_str(" ORDER BY started_at DESC");
    query.push_str(&format!(" LIMIT {}", limit));

    // Execute query (simplified - actual implementation would use prepared statements)
    let rows = db.query(&query, &[]).await?;

    println!("\n{}", colored::Colorize::bold("Agent Runs"));
    println!("{}", "=".repeat(120));

    let mut table = comfy_table::Table::new();
    table.set_header(vec!["Run ID", "Version", "Started", "Status", "Decisions", "Cost", "Overall Score"]);

    for row in rows {
        table.add_row(vec![
            row.get::<_, uuid::Uuid>("run_id").to_string()[..8].to_string(),
            row.get::<_, String>("agent_version"),
            row.get::<_, chrono::DateTime<chrono::Utc>>("started_at").format("%Y-%m-%d %H:%M").to_string(),
            row.get::<_, String>("status"),
            row.get::<_, Option<i32>>("total_decisions").map(|d| d.to_string()).unwrap_or_else(|| "N/A".to_string()),
            format!("${:.2}", row.get::<_, Option<f64>>("total_cost_usd").unwrap_or(0.0)),
            format!("{:.1}", row.get::<_, Option<f64>>("overall_score").unwrap_or(0.0)),
        ]);
    }

    println!("{table}\n");

    Ok(())
}
```

---

## Testing

### Unit Tests

`eval-cli/tests/test_commands.rs`:

```rust
#[tokio::test]
async fn test_query_metrics() {
    let db = setup_test_database().await;
    let run_id = insert_test_run(&db).await;

    // Test query metrics command
    let result = commands::query::query_metrics(&run_id.to_string(), &db).await;
    assert!(result.is_ok());
}

#[tokio::test]
async fn test_compare_runs() {
    let db = setup_test_database().await;
    let run_id1 = insert_test_run(&db).await;
    let run_id2 = insert_test_run(&db).await;

    let result = commands::compare::compare_runs(
        &run_id1.to_string(),
        &run_id2.to_string(),
        &db
    ).await;
    assert!(result.is_ok());
}

#[tokio::test]
async fn test_export_csv() {
    let db = setup_test_database().await;
    let run_id = insert_test_run(&db).await;

    let temp_file = tempfile::NamedTempFile::new().unwrap();
    let result = commands::export::export_metrics(
        &run_id.to_string(),
        "csv",
        Some(temp_file.path().to_str().unwrap()),
        &db
    ).await;

    assert!(result.is_ok());
    assert!(temp_file.path().exists());
}
```

---

## Definition of Done

- [ ] All command categories implemented
- [ ] Query, compare, export, report, list commands working
- [ ] Multiple output formats (table, JSON, CSV)
- [ ] Color-coded terminal output
- [ ] Error handling for all edge cases
- [ ] Help documentation complete
- [ ] All unit tests pass
- [ ] Integration tests pass
- [ ] CLI binary builds successfully

---

## Usage Examples

```bash
# Query metrics for a run
eval-cli query metrics a1b2c3d4-...

# Compare two runs
eval-cli compare runs a1b2c3d4-... e5f6g7h8-...

# Compare agent versions
eval-cli compare versions v0.5.2 v0.5.3

# Export to CSV
eval-cli export metrics a1b2c3d4-... --format csv --output results.csv

# List recent runs
eval-cli list runs --limit 10

# List runs for specific version
eval-cli list runs --version v0.5.3

# Generate summary report
eval-cli report summary a1b2c3d4-... --format markdown
```

---

## References

- [docs/evaluation/EVALUATION_OVERVIEW.md](../docs/evaluation/EVALUATION_OVERVIEW.md#analysis-tools)
- [clap documentation](https://docs.rs/clap/)
- [comfy-table documentation](https://docs.rs/comfy-table/)
