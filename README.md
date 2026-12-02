# PesaPap Growth Analytics (`plp-da-a7-pesapap-growth-analytics`)

End-to-end growth analytics, SQL reporting, customer segmentation, cohort retention, and A/B test evaluation for **PesaPap**, a Kenyan digital-payments startup.

---

### Headline Recommendation
**Roll out the simplified onboarding screen (Group B) to 100% of new users.** Group B increased onboarding conversion from **10.46%** to **13.81%** (**+3.34 percentage points**, **+32.0% relative lift**, $\chi^2 = 7.51$, $p = 0.0061$, 95% CI **[1.01%, 5.67%]**). At 10,000 monthly signups and **KES 3,652** ARPU, full rollout adds approximately **KES 1,221,424/month** in incremental TPV (at least **KES 370,308/month** conservatively).

---

### Relational Database Schema (`pesapap.db`)

| Table | Primary Key | Foreign Keys | Description |
| :--- | :--- | :--- | :--- |
| **`users`** | `user_id` | — | Registered user profiles (`user_id`, `signup_date`, `county`, `acquisition_channel`) for 3,000 users. |
| **`transactions`** | `txn_id` | `user_id` $\rightarrow$ `users(user_id)` | Payment transactions (`txn_id`, `user_id`, `txn_date`, `product`, `amount` in KES) across 12,000 records. |
| **`experiment`** | `user_id` | `user_id` $\rightarrow$ `users(user_id)` | Randomized onboarding A/B test assignments (`user_id`, `group` [`A` or `B`], `converted` [`0` or `1`]). |

---

### Repository Structure

```text
plp-da-a7-pesapap-growth-analytics/
├── .gitignore
├── README.md
├── generate_data.py
├── pesapap_analysis.ipynb
├── requirements.txt
├── reports/
│   └── growth_memo.md
└── sql/
    └── queries.sql
```

---

### How to Run

1. **Install dependencies:**
   ```bash
   pip install -r requirements.txt
   ```
2. **Generate the raw CSV datasets (`seed 77`):**
   ```bash
   python generate_data.py
   ```
3. **Run the analysis notebook top-to-bottom:**
   Open `pesapap_analysis.ipynb` in Jupyter / VS Code (or execute via `jupyter nbconvert --to notebook --execute --inplace pesapap_analysis.ipynb`) to rebuild `pesapap.db`, run every query in `sql/queries.sql`, generate the KPI scorecard, RFM segments, cohort heatmap, and A/B test statistical evaluation.
