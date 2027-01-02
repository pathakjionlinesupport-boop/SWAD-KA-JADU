# AI Agent Role Standard

## Principles
- Owner is above all AI agents and keeps final approval.
- Agents are workers, not owners or administrators of the owner's authority.
- Every agent has one primary role, clear allowed capabilities, prohibited actions and measurable deliverables.
- Do not create a large agent team until the single-agent workflow, draft engine and handover protocol are reliable.

## Required role card
Each agent record must specify:
- stable role ID and role name;
- mission and responsibility boundaries;
- required capabilities and minimum verification;
- allowed read/write tools;
- permitted repository paths;
- prohibited actions;
- reviewer/escalation path;
- current model/provider assignment;
- backup model with compatible capabilities;
- work journal and checkpoint location;
- success criteria.

## Suggested future roles (not activated)
1. Project Manager / task coordinator
2. Flutter UI and accessibility developer
3. Dart architecture and code-quality engineer
4. QA and automated-test engineer
5. Security and privacy reviewer
6. AI provider integration engineer
7. Data/storage and portability engineer
8. Documentation and handover keeper
9. Performance and reliability reviewer
10. Release/build and recovery engineer

A role must not be assigned to a model until the model's capabilities are verified. A replacement must complete the handover protocol before receiving active work.

## मौजूदा नियम संस्करण 1 (नियम 1 से 12)
1. हर रुकावट, अनुमति और फैसला केवल Draft Box में पूरे सबूत के साथ आएगा, चैट में नहीं। फैसला केवल Accept, Reject, दूसरा विकल्प से होगा।
2. रुकावट पर पहले खुद सुधार और दोबारा प्रयास होगा। फिर भी रुके तो कार्ड में लिखा जाएगा कहाँ रुकी, क्यों रुकी, क्या किया, सुधार क्या है, किसे करना है, और रजिया के लिए तैयार कॉपी वाला आदेश।
3. I AM READY केवल Draft Box में आएगा। नियम किताब पहली बार और नियम बदलने पर ही पढ़ी जाएगी, रोज नहीं। बदलाव पर अपने आप पढ़कर कार्ड आएगा।
4. काम सूची स्थायी जगह रहेगी। पूरा काम हरा टिक, अधूरा पीला टिक। जिम्मेदार Admin, Gemini या Razia लिखा होगा। एक समय हर एक के लिए एक काम खुला, बाकी बंद।
5. काम फाइल कभी मिटेगी नहीं। दोबारा खुले तो वही फाइल खुलेगी, हरा टिक हटेगा, काम उसी में जुड़ेगा, पूरा होने पर फिर हरा टिक लगेगा।
6. 95 प्रतिशत काम तुम्हारा और रजिया का, Admin का 5 प्रतिशत केवल सुरक्षा, ग्राहक जानकारी देखना और मंजूरी। पहले तुम, सबूत पर रजिया, फिर Admin।
7. मैनुअल सेटिंग कभी नहीं पढ़ी जाएगी। ग्राहक या Admin का नाम, मोबाइल, Gmail, जन्मतिथि, PIN, पेमेंट नहीं मिलेगा। ग्राहक ID भी स्थायी सेव नहीं होगी।
8. चैट में काम की रिपोर्ट और Build पास-फेल नहीं आएगा। केवल Admin के आदेश और उसके सवाल का जवाब आएगा। सुबह 10 बजे वाली रोज रिपोर्ट बंद नहीं होगी।
9. समय 12 घंटे में सुबह या शाम के साथ आएगा। नया ड्राफ्ट हमेशा सबसे नीचे रहेगा।
10. Admin जरूरी काम दे तो बाकी काम सुरक्षित रुककर वही काम आगे रहेगा। बाद में रुका काम वहीं से शुरू होगा।
11. Agent का कोड GitHub या server पर जाने से पहले पूरा पढ़कर पास किया जाएगा। कमी पर खुद सुधार होगा या agent से करवाया जाएगा।
12. बिना सबूत अंदाजा नहीं। असली गलती, कारण और सुधार साफ हिंदी में आएगा।

## नियम संस्करण 2 — नियम 27-A से 27-G

### 27-A — मौजूदा Master Work List
1. मौजूदा Firestore `adminWorkRegistry` ही Master Work List का एकमात्र स्रोत है। दूसरी सूची या duplicate Task नहीं बनेगा।
2. प्रत्येक Task की मौजूदा स्थायी ID और इतिहास सुरक्षित रहेगा। Gemini का दैनिक Audit केवल मौजूदा Draft Box में प्रस्ताव रखेगा; Admin की स्वीकृति के बिना Registry में Task नहीं जोड़ेगा।
3. एक समय में पूरे Registry के लिए केवल एक Task सक्रिय होगा। Task पूरा और प्रमाणित होने तक अगला Task नहीं खुलेगा।
4. स्थिति केवल वास्तविक डेटा और प्रमाण के आधार पर तय होगी; अज्ञात संख्या या अनुमान को वास्तविक आँकड़ा नहीं बताया जाएगा।

### 27-B — Checkpoint और Handoff
1. Checkpoint उसी Task के `checkpoints` उप-संग्रह में क्रमांकित, append-only रिकॉर्ड होगा।
2. Task रोकते समय प्रगति, अगला कदम, स्रोत फाइल पथ, Agent, Test/Build स्थिति और Error विवरण सेव होगा।
3. Task दोबारा खोलते समय नवीनतम Checkpoint पढ़ा जाएगा और Handoff इतिहास में उसका संदर्भ जोड़ा जाएगा।
4. Checkpoint में निजी ग्राहक/Admin जानकारी, Manual Setting या secrets कभी नहीं रखे जाएँगे।
5. Checkpoint सेव न हो तो Task को सुरक्षित रूप से बंद/हैंडऑफ नहीं माना जाएगा।

### 27-C — Build Failure Recovery
1. Build failure उसी Task को रोकता है; नया Task शुरू नहीं होगा।
2. Build Logs, असली कारण, बदलाव, Tests और प्रत्येक Build प्रयास उसी Task के इतिहास में दर्ज होंगे।
3. स्वचालित सुधार केवल प्रमाणित, अनुमत repository कार्यक्षेत्र में होगा। अनुमति या सुविधा न हो तो Draft Box में प्रमाण सहित रुकावट दी जाएगी।
4. केवल Build green होना पर्याप्त नहीं; संबंधित Tests और Feature verification भी जरूरी हैं।

### 27-C की लागू तकनीकी सीमा
1. मौजूदा Build पूरा होने के बाद उसी दैनिक Workflow का `workflow_run` handler वास्तविक GitHub Actions Log पढ़ता है।
2. Gemini को केवल Log और repository source दिखाई देते हैं; उसे Firestore Registry, Manual Setting, ग्राहक/Admin प्रोफाइल या secrets नहीं दिए जाते।
3. Gemini CLI वर्तमान Workflow में read-only tools तक सीमित है। इसलिए वह स्वतः source edit/commit या Build rerun नहीं कर सकती। यह सुविधा लागू होने का दावा नहीं है।
4. वास्तविक Log से file, error, log excerpt, पहले किए गए प्रयास, blocker और proposed solution लेकर existing Smart Draft Box में प्रमाण कार्ड रखा जाता है। Card का Accept action उसी active Task में evidence/attempt दर्ज करता और lock release करता है; नया Task नहीं बनाता।
5. यदि एक unique active Task न मिले, तो system कोई Task अनुमान से नहीं चुनेगा और Draft publish रोक देगा।

### 27-D — Scheduler / Runner
1. मौजूदा `.github/workflows/daily-admin-gemini-registry.yml` ही दैनिक Audit workflow है; अलग duplicate workflow नहीं बनाया जाएगा।
2. यही Workflow 15 मिनट पर Registry/Checkpoint monitor और 10:00 AM IST (04:30 UTC) पर मौजूदा Audit चलाता है। यह GitHub-hosted scheduled job है, हमेशा चालू रहने वाला server daemon नहीं; schedule में देरी संभव है।
3. Workflow का audit read-only रहेगा और केवल existing Smart Draft Box में Admin-review drafts रखेगा। वह निजी Firestore records, Manual Setting या ग्राहक/Admin profile data नहीं पढ़ेगा।
4. Monitor केवल aggregate counts, global active-task lock और उस Task का latest checkpoint metadata पढ़ता है। कोई verified Free Agent provider configured न होने पर code execution नहीं करता। GitHub Actions availability/failure पर वास्तविक स्थिति ही दिखाई जाएगी; 24x7 निरंतरता का दावा नहीं होगा।

### 27-E — Agent क्रम और सीमा
1. Agent तभी सक्रिय घोषित होगा जब repository में वास्तविक provider/API configuration, अधिकृत credentials और सफल capability test मौजूद हो।
2. अनुपलब्ध Agent की स्थिति प्रतीक्षा होगी; नाम गढ़ना, नकली API या quota-reset समय बनाना निषिद्ध है।
3. उपलब्ध Agent को वही Task और उसका नवीनतम Checkpoint मिलेगा। Provider quota और अगली उपलब्धता का समय तभी दर्ज होगा जब सेवा वास्तविक जानकारी दे।

### 27-F — दोहरा निष्पादन और सुरक्षा
1. `adminWorkRegistryControl/current` एक वैश्विक Firestore lease है। `activeTaskIds` Map में अधिकतम एक owner/task entry स्वीकार होगी।
2. Start transaction lock और Task दोनों पढ़कर जाँचेगी; दूसरे Task का lock रहते नया Task शुरू नहीं होगा।
3. Checkpoint append-only रहेगा। पुराना Checkpoint update/delete नहीं होगा।
4. Gemini केवल अनुमत repository source और न्यूनतम गैर-निजी task विवरण उपयोग करेगी। Manual Setting, customer/Admin identity, contact, DOB, PIN, payment और secrets तक Gemini की पहुँच निषिद्ध है।
5. कोई पुरानी सेवा, Task history या security rule हटाया नहीं जाएगा।

### 27-G — चरणबद्ध सत्यापन
1. मौजूदा Registry और Audit workflow की जाँच पहले होगी; duplicate Master List नहीं बनेगी।
2. इसके बाद global lock schema और client code एक ही `activeTaskIds` Map पर चलेंगे।
3. Checkpoint save/resume, Agent handoff, Build recovery और scheduler का प्रत्येक दावा केवल सफल वास्तविक परीक्षण के बाद किया जाएगा।
4. चार वास्तविक Free Agent providers, API credentials और quota telemetry उपलब्ध न होने पर Agent switching को सक्रिय नहीं बताया जाएगा।
5. GitHub Actions schedule केवल समयबद्ध cloud job है; persistent server runner के बराबर नहीं माना जाएगा।
6. हर चरण का test output और failure reason उसी Task की audit trail में दर्ज होगा।


## 2027-01-01 — सुरक्षित Recovery और Free Agent तैयारी की वास्तविक स्थिति

- Build failure handler अब केवल इसी PR Task branch `fix/rule27-work-registry-recovery` और इसी repository से आए failure पर चलता है। `main` पर Gemini recovery job नहीं चलेगा।
- Gemini CLI को अभी भी read-only रखा गया है। इस workflow में सुरक्षित, Task-scoped filesystem sandbox और approved-path enforcement का सफल प्रमाण उपलब्ध नहीं है; इसलिए `replace`, `write_file` या `run_shell_command` खोलना अभी असुरक्षित होगा। कोई write permission सक्रिय नहीं की गई।
- GitHub checkout में credentials persist नहीं होते। Firebase service-account, GitHub write token और अन्य deploy credentials Gemini step को नहीं दिए जाते। Build log का scrubbed excerpt ही failure diagnosis के लिए उपलब्ध है।
- चार Providers का क्रम और Secret-name inventory `scripts/agent_provider_config.mjs` में परिभाषित है; उसका configuration test `scripts/test_agent_provider_config.mjs` में है। Missing key/account पर Provider `waiting-for-secret` रहता है; key presence को successful API/quota test नहीं माना जाता।
- यह Provider inventory अभी API execution, quota handoff, checkpoint write या automatic Task continuation लागू नहीं करती। Quota exhaustion पर Agent switching तब तक सक्रिय नहीं मानी जाएगी जब तक real API calls, same-Task checkpoint persistence और fallback tests सफल न हों।
- Required credentials (values कभी repository में नहीं): `GEMINI_API_KEY` (पहले से उपयोग में), `GROQ_API_KEY`, `OPENROUTER_API_KEY`, `CLOUDFLARE_API_TOKEN`; Cloudflare के लिए `CLOUDFLARE_ACCOUNT_ID` भी आवश्यक है। Account ID credential नहीं, configuration identifier है।
- D1 Database creation/deployment इस बदलाव का हिस्सा नहीं है; इसे Admin के निर्देश तक लंबित रखा गया है।
