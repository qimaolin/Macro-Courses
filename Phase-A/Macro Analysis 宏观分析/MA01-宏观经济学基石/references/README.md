# MA01 参考资源

> 本目录存放 MA01 课程中引用的外部资料摘要、数据获取指引和延伸阅读。
>
> **数据声明：** 所有外部数据链接和引用标注了获取日期。经济数据可能被后续修正，请在使用前核对最新版本。

---

## 数据获取指引

### FRED 序列速查

| 序列名 | 含义 | 频率 | 单位 |
|--------|------|------|------|
| GDP | 名义 GDP | 季度 | 十亿美元（年化） |
| GDPC1 | 实际 GDP（2017 年链式美元） | 季度 | 十亿美元（年化） |
| DFII10 | 10 年期 TIPS 收益率（实际利率代理） | 日度 | 百分比 |
| DGS10 | 10 年期国债收益率（名义利率代理） | 日度 | 百分比 |
| FEDFUNDS | 联邦基金利率（有效） | 月度 | 百分比 |
| CPIAUCSL | CPI（所有城市消费者，全项） | 月度 | 指数（1982-84=100） |
| UNRATE | 失业率 | 月度 | 百分比 |
| PAYEMS | 非农就业总人数 | 月度 | 千人 |

获取方式：
1. 访问 https://fred.stlouisfed.org/
2. 搜索序列名 → 选择时间范围 → Download as CSV/Excel
3. Python 用户可使用 `pandas_datareader` 或 `fredapi` 包

### Excel 用户指引
- FRED 网站直接支持下载 Excel 格式
- 在图表下方点击 "Download" → 选择 "Excel" 格式
- 数据下载后可在 Excel 中直接制图

---

## 关键政策文件

### 美联储 FOMC 声明
- 2020 年 3 月 15 日紧急降息声明（降至 0-0.25%）——COVID 应对
- 2020 年 3 月 23 日 FOMC 声明（无限量 QE 启动）
- 来源：Federal Reserve, FOMC Statements, https://www.federalreserve.gov/monetarypolicy/fomccalendars.htm
- 获取日期：2025-07

### 美国财政刺激
- CARES Act（2020 年 3 月，约 $2.2 万亿）
- American Rescue Plan Act（2021 年 3 月，约 $1.9 万亿）
- 来源：U.S. Congress, 获取日期：2025-07

---

## 教材章节对照

| MA01 课程节 | Mankiw 对应 | Blanchard 对应 |
|------------|-------------|---------------|
| L1 IS-LM | Ch.11-12 | Ch.3-5 |
| L2 AD-AS | Ch.13-14 | Ch.6-8 |
| L3 Phillips 曲线 | Ch.14 | Ch.8-9 |
| L4 Solow 增长 | Ch.8-10 | Ch.10-13 |
| L5 财政政策 | Ch.12, 19 | Ch.3, 22-23 |
| L6 FRED 实操 | — | — |

---

## 延伸阅读

- Bernanke, B. (2015). *The Courage to Act*. 时任美联储主席对 2008 金融危机的回忆录——理解 IS-LM 框架在真实政策决策中如何被使用。
- Romer, C. (2011). "What Do We Know About the Effects of Fiscal Policy?" *Journal of Economic Perspectives*. 财政乘数的经典综述——L5 的深度参考。
- Solow, R. (1956). "A Contribution to the Theory of Economic Growth." *Quarterly Journal of Economics*. L4 增长理论的原论文——不要求精度阅读，但读几页原文有助于理解模型假设从哪里来。

---

> **声明：** 以上资源链接和引用标注了获取日期（2025-07）。外部链接可能变更，经济数据可能被修正。
