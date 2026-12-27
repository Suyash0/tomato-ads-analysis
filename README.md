# Tomato Ads | Boost advertising analysis

[Dashboard and analyst](https://tomato-ads-api.onrender.com/) · [Executive PDF and CFO memo](https://tomato-ads-api.onrender.com/report.pdf) · [15 answers and SQL](https://tomato-ads-api.onrender.com/answers) · [API documentation](https://tomato-ads-api.onrender.com/docs)

The notebooks cover validation, attribution, matched difference-in-differences, the week 21 investigation and dashboard exports. For local review, place the organizer-provided files in data/ and run the numbered notebooks in order with Python, DuckDB, pandas, NumPy, matplotlib and Jupyter. The data and saved notebook outputs are excluded. The business SQL uses the views defined in notebook 10.

The analyst matches supported phrases to read-only SQL templates over aggregates. Try `CTR by city` or select a question from the dashboard. The restaurant view compares groups by city, month and cuisine. Analyst queries use the full period independently of dashboard filters.

The first 20 metric prompts scored 15/20. After alias changes the same set scored 20/20 in regression testing. These tests cover four metrics. Hidden-question accuracy is unknown. AI tools assisted with code, debugging, report drafting and deployment.
