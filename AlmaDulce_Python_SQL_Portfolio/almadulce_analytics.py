"""
AlmaDulce — Personalized Natural Skincare Analytics (Python + SQL)
Author: Sabri Kerem Erbaş
Description:
    Loads relational D2C e-commerce datasets (customers, products, orders) into SQLite,
    runs business intelligence SQL queries from almadulce_sql_analysis.sql,
    and exports publication-ready charts for marketing and unit-economics analysis.
"""

import os
import sqlite3
import numpy as np
import pandas as pd
import matplotlib.pyplot as plt
import seaborn as sns

DATA_DIR = "data"
CHARTS_DIR = "charts"
SQL_FILE = "almadulce_sql_analysis.sql"
DB_PATH = os.path.join(DATA_DIR, "almadulce.db")

os.makedirs(CHARTS_DIR, exist_ok=True)


def build_sqlite_db():
    conn = sqlite3.connect(DB_PATH)
    for tbl in ["customers", "products", "orders"]:
        df = pd.read_csv(os.path.join(DATA_DIR, f"{tbl}.csv"))
        df.to_sql(tbl, conn, if_exists="replace", index=False)
    return conn


def run_sql_queries(conn):
    with open(SQL_FILE, "r", encoding="utf-8") as f:
        raw_sql = f.read()
    q_blocks = [part.strip() for part in raw_sql.split(";") if "SELECT" in part]
    return [pd.read_sql_query(q, conn) for q in q_blocks]


def generate_charts(df_monthly, df_quiz, df_gen_ch, df_skin):
    sns.set_theme(style="whitegrid")
    SAGE, SLATE, CORAL, MIST = "#2D4A3E", "#4A6B82", "#C85A32", "#7EA1B2"

    # 1. Monthly Revenue & Orders
    fig, ax1 = plt.subplots(figsize=(10, 5))
    x = np.arange(len(df_monthly))
    ax1.bar(x, df_monthly["total_revenue_try"] / 1000, color=SAGE, alpha=0.88, width=0.58)
    ax1.set_ylabel("Monthly Revenue (Thousand ₺)", color=SAGE, fontweight="bold")
    ax1.set_xticks(x)
    ax1.set_xticklabels(df_monthly["year_month"], rotation=35, ha="right")
    ax2 = ax1.twinx()
    ax2.plot(x, df_monthly["completed_orders"], color=SLATE, marker="o", linewidth=2.5)
    ax2.set_ylabel("Completed Orders", color=SLATE, fontweight="bold")
    ax2.grid(False)
    plt.title("AlmaDulce — Monthly D2C Revenue & Completed Orders Growth (2026)", fontweight="bold", color=SAGE)
    plt.tight_layout()
    plt.savefig(os.path.join(CHARTS_DIR, "01_monthly_revenue_orders.png"), dpi=180)
    plt.close()

    # 2. Online Skin Analysis Impact
    fig, axes = plt.subplots(1, 3, figsize=(12.5, 4.4))
    axes[0].bar(df_quiz["analysis_group"], df_quiz["avg_order_value_try"], color=[MIST, SAGE], width=0.5)
    axes[0].set_title("Average Order Value (₺)", fontweight="bold", color=SAGE)
    axes[1].bar(df_quiz["analysis_group"], df_quiz["repeat_customer_pct"], color=[MIST, SLATE], width=0.5)
    axes[1].set_title("Repeat Customer Rate (%)", fontweight="bold", color=SAGE)
    axes[2].bar(df_quiz["analysis_group"], df_quiz["return_rate_pct"], color=[CORAL, SAGE], width=0.5)
    axes[2].set_title("Product Return Rate (%)", fontweight="bold", color=SAGE)
    plt.tight_layout()
    plt.savefig(os.path.join(CHARTS_DIR, "02_skin_analysis_impact.png"), dpi=180)
    plt.close()

    # 3. Skin Type x Product Category Heatmap
    pivot_sk = df_skin.pivot(index="skin_type", columns="category", values="completed_orders").fillna(0)
    plt.figure(figsize=(9.5, 5.0))
    sns.heatmap(pivot_sk, annot=True, fmt=".0f", cmap="BuGn", linewidths=0.6)
    plt.title("AlmaDulce — Completed Orders by Skin Type & Product Category", fontweight="bold", color=SAGE)
    plt.tight_layout()
    plt.savefig(os.path.join(CHARTS_DIR, "03_skin_type_category_heatmap.png"), dpi=180)
    plt.close()

    # 4. Channel x Gender Net Margin
    plt.figure(figsize=(9.5, 5.0))
    sns.barplot(data=df_gen_ch, x="channel", y="net_margin_pct", hue="gender", palette={"Female": SAGE, "Male": SLATE})
    plt.title("AlmaDulce — Net Profit Margin (%) by Sales Channel & Gender", fontweight="bold", color=SAGE)
    plt.tight_layout()
    plt.savefig(os.path.join(CHARTS_DIR, "04_channel_gender_margin.png"), dpi=180)
    plt.close()


if __name__ == "__main__":
    conn = build_sqlite_db()
    df_monthly, df_quiz, df_gen_ch, df_skin, df_skus, df_loyalty = run_sql_queries(conn)
    print("Online Skin Analysis Impact:\n", df_quiz)
    print("\nSoul Points Loyalty LTV:\n", df_loyalty)
    generate_charts(df_monthly, df_quiz, df_gen_ch, df_skin)
    conn.close()
    print("Analysis complete. Charts saved in ./charts/")
