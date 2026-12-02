# Growth Experiment & Performance Memo: Simplified Onboarding Flow

**To:** Head of Growth, PesaPap  
**From:** Data Analytics Team  
**Subject:** Onboarding A/B Test Evaluation & H1 2026 Growth Performance  

---

### Result
In our randomized onboarding experiment ($N = 3,000$ new users split into Control Group A [$n = 1,443$] and Simplified Flow Group B [$n = 1,557$]), **conversion rose from 10.46% (151/1,443) in Group A to 13.81% (215/1,557) in Group B**—an absolute lift of **+3.34 percentage points** and a **relative lift of +31.96%**. A chi-square test of independence confirms the lift is statistically significant at $\alpha = 0.05$ ($\chi^2 = 7.51$, $p = 0.0061$), with a 95% confidence interval for the true difference of **[1.01%, 5.67%]**.

Across validated post-signup activity ($N = 8,263$ valid transactions after excluding 3,737 pre-signup timestamp anomalies), PesaPap generated **KES 10,956,778** in Total Transaction Value across **2,716** active users (90.5% activation), an Average Transaction Value (ATV) of **KES 1,326**, **3.04** average transactions per active user, and full-month MoM TPV growth averaging **+44.9%** from February to May 2026.

### Impact
Assuming PesaPap acquires **10,000 new signups per month**, rolling out the simplified onboarding screen (Group B) yields approximately **334 additional converted users per month** (conservative floor: **101 users/month** at the 95% CI lower bound). At PesaPap's observed ARPU of **KES 3,652** per registered user, this generates roughly **KES 1,221,424 in incremental monthly transaction value** (at least **KES 370,308/month** conservatively), or **KES 14,657,083 annualized**.

### Recommendation
**Roll out the simplified onboarding screen (Group B) to 100% of new PesaPap users immediately.** During the first 30 days post-launch, monitor:
1. Downstream 30-day transaction activation and repeat frequency to confirm Group B converts transact at the same rate as Group A.
2. KYC completion, fraud flags, and support tickets to verify that simplifying the signup screen does not weaken identity checks.
3. Engineering remediation of the logging pipeline bug that caused 3,737 transactions (31.14%) to carry timestamps earlier than `signup_date`.

### Caveats
* **Downstream Quality Not Observed in Experiment Table:** `experiment.csv` tracks initial onboarding conversion (`converted`), not long-term transaction value or KYC rejection rates.
* **Data Integrity Anomaly (`txn_date < signup_date`):** 31.14% of raw transactions (3,737 of 12,000) preceded the user's `signup_date` and were excluded from post-signup KPIs.
* **Partial Calendar Boundary Months:** Transaction logs span January 15 to June 13, 2026; partial-month boundaries in January and June depress raw monthly totals and diagonal cohort retention cells.
