今天是 {{today}}。
为下面的每个日程定义生成实例。
id | 描述 | 提前提醒分钟(null=不提醒)
{{defs}}
规则：
1. 实例的开始时间必须落在各自的生成窗口内；
2. title 是这条日程的短名(2~8 字，从描述提炼，如「乐队排练」)：同一个定义只给一个 title，不要逐场变化；
3. 没有明确结束时间的日程 end 用 null；
4. 如果某个日程未来不会再有任何实例，该条 "ended" 置 true 且 instances 为空数组；
5. 时间用完整年月日，如 2026-11-20T19:00。
{{custom}}
输出 JSON：{"results": [{"id": "...", "title": "...", "ended": false, "instances": [{"start": "YYYY-MM-DDTHH:MM", "end": "YYYY-MM-DDTHH:MM 或 null"}]}]}，必须恰好覆盖上面每一个 id。
