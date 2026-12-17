# Innovation: analytics dashboard

- **Option:** Analytics dashboard
- **Tool:** Power BI, connected live to the Oracle database
- **Shows:** win rate, net profit, maximum drawdown, profit by account and month, rejected trades by rule, with filters
- **Rule:** business rules stay in PL/SQL; Power BI only reads the data
- **Tool version:** see Help → About in Power BI
- **How to run:** first script 15, then open TradeGuard_Dashboard.pbix
- **Connection:** server localhost:1521/gi_20251ima004_elyse_trade_db, user tg_dashboard, password <your_password>
- **Update:** click Refresh
- **Security:** the user can only read 3 views, so it can't change data
- **Screenshots:** in innovation/screenshots/
