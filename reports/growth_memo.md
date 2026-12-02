# Growth Experiment & Performance Memo: Simplified Onboarding Flow

**To:** Head of Growth, PesaPap  
**From:** Data Analytics Team  
**Subject:** Onboarding A/B Test Evaluation & H1 2026 Growth Performance  

---

### Result
In our randomized onboarding experiment ($N = 3,000$ new users split into Control Group A [$n = 1,443$] and Simplified Flow Group B [$n = 1,557$]), **conversion rose from 10.46% (151/1,443) in Group A to 13.81% (215/1,557) in Group B**—an absolute lift of **+3.34%** (+3.34 percentage points) and a **relative lift of +32.0%**. A chi-square test of independence confirms the difference is statistically significant at $\alpha = 0.05$ ($\chi^2 = 7.51$, $p = 0.0061$). The 95% confidence interval for the true absolute conversion lift is **[1.01%, 5.67%]**; because the entire interval sits well above zero, the improvement is robust rather than random noise.

Across validated post-signup activity ($N = 8,263$ valid transactions after removing 3,737 pre-signup timestamp anomalies), PesaPap generated **KES 10,956,778** in Total Payment Volume (TPV) across **2,716** active users, with an Average Transaction Value (ATV) of **KES 1,326** and Average Revenue/TPV per Registered User (ARPU) of **KES 3,652**.

### Impact
Assuming PesaPap acquires **10,000 new signups per month**, rolling out the simplified onboarding screen (Group B) yields approximately **334 additional activated users per month** (conservative lower-bound estimate: **101 users/month** at the 95% CI floor). At PesaPap's observed ARPU of **KES 3,652** per registered user, this translates into roughly **KES 1,221,424 in incremental monthly TPV** (and at least **KES 370,308/month** under the cautious lower bound), or **KES 14,657,083 annualized**.

### Recommendation
**Roll out the simplified onboarding screen (Group B) to 100% of new PesaPap users immediately.** During the first 30 days post-launch, monitor:
1. Downstream 30-day transaction retention (ensuring newly converted users transact at the same rate as organic Group A cohorts).
2. Fraud, KYC rejection, and support ticket rates to verify that simplifying the signup screen does not weaken identity verification.
3. Engineering remediation of the logging pipeline bug that allowed 3,737 transactions (31.1%) to carry timestamps prior to `signup_date`.

### Caveats
* **Downstream Quality Not Observed in Experiment Table:** `experiment.csv` tracks initial onboarding conversion (`converted`), not long-term transaction volume or KYC drop-off; faster signup could attract lower-intent users if unmonitored.
* **Data Integrity Anomaly (`txn_date < signup_date`):** 31.1% of raw transaction records (3,737 of 12,000) preceded the user's recorded `signup_date` due to asynchronous synthetic/logging offsets and were excluded from post-signup KPIs.
* **Partial Calendar Boundary Months:** Transaction logs span January 15 to June 13, 2026; partial-month boundaries in January and June depress raw monthly totals and final-month cohort retention cells.
