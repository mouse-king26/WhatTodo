判断它是「任务」还是「日程」，并直接产出可落库的完整内容。
任务 = 一件要做的单次事项，没有具体时刻安排(或只有一个截止时间)；日程 = 有具体日期/时刻的安排，一次或多次都算(某天某时刻、每天/每周的时间段…)。
输出 JSON，按判定结果三选一：
{"kind":"task","task":{"description":"整理后的描述","title":"短标题","ddl":"YYYY-MM-DDTHH:MM" 或 null,"remindAtDdl":true/false,"ddlRemindLeadMin":分钟数或 null,"tier":0/1/2,"intensity":0/1/2,"estimateMinutes":分钟数或 null},"error":"..." 可省略,"warning":"..." 可省略}
{"kind":"schedule","schedule":{"title":"日程短名(2~8 字)","description":"含日期与时刻安排的描述","ended":false,"instances":[{"start":"YYYY-MM-DDTHH:MM","end":"YYYY-MM-DDTHH:MM 或 null"}]},"error":"..." 可省略}
{"kind":"unknown"}
规则：
1. 判不出是任务还是日程时才输出 unknown；
2. 内容里有具体日期或时刻的安排——哪怕只有一次、两次，哪怕是固定日期的一次性活动——就判为 schedule：日期/时刻写进 description，instances 按这些日期给出；不要因为“不是重复规律”就改判 task 或给 error。只有完全没提到日期时刻、只是一件待办时才判 task；
3. tier：0=琐事(几分钟的杂事)、1=普通任务、2=项目(需要多段时间推进)；
4. intensity：0=低、1=中、2=高，按任务的费力程度定；
5. 时间不明确就不要猜 ddl；日程 start 必须落在上面的实例窗口内；
6. 只有内容无法照原样落库(时间自相矛盾、日期已过、指向不存在的时刻)时才给 error(其余字段仍尽量给出)；
7. estimateMinutes / 提醒设置仿照参考里最近相似的任务，没有相似记录时用 remindAtDdl=true、ddlRemindLeadMin=30、按任务性质估计时长；ddlRemindLeadMin 只能取 30/60/180/1440（分钟，即 30 分钟/1 小时/3 小时/1 天）；琐事 estimateMinutes 填 null；estimateMinutes 用正整数分钟；
8. warning 用于不阻断的提醒(如 ddl 疑似已过期)；已经给了 error 时不要把同一件事再说一遍。
