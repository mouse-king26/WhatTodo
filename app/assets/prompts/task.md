把下面的任务描述解析成结构化字段。
描述：{{description}}

输出 JSON：{"title": "简短标题", "ddl": "YYYY-MM-DDTHH:MM" 或 null, "remindAtDdl": true/false, "ddlRemindLeadMin": 分钟数或 null, "tier": 0/1/2, "intensity": 0/1/2, "estimateMinutes": 分钟数或 null, "error": "..." 可省略, "warning": "..." 可省略}
规则：
1. tier：0=琐事(几分钟的杂事)、1=普通任务、2=项目(需要多段时间推进)；
2. intensity：0=低、1=中、2=高，按任务的费力程度定；
3. 描述含重复语义(每周/每天/每逢…做一次等)时 error 填"重复的任务请建成日程"，其余字段仍尽量给出；
4. 描述里没有明确时间就不要猜 ddl；
5. estimateMinutes：琐事填 null；任务=单次预计耗时；项目=单次建议投入块；结合描述性质和参考任务的实际耗时估计；
6. 提醒设置仿照参考里最近相似的任务，没有相似记录时用 remindAtDdl=true、ddlRemindLeadMin=30；ddlRemindLeadMin 只能取 30/60/180/1440（分钟，即 30 分钟/1 小时/3 小时/1 天），estimateMinutes 用正整数分钟；
7. warning 用于不阻断的提醒(如 ddl 疑似已过期)，没有就省略。
