-- Question bank for Grade 8 TIMSS practice.
-- Source material: the supplied TIMSS 2023 science and mathematics guides.
-- Each topic has 10 questions, so a five-question attempt can be different
-- each time. Correct answers are stored in questions.metadata.correct_option_key.

BEGIN;

INSERT INTO subjects (name, code)
VALUES ('Science', 'science'), ('Mathematics', 'mathematics')
ON CONFLICT (code) DO UPDATE SET name = EXCLUDED.name;

INSERT INTO topics (subject_id, name)
SELECT s.id, v.name
FROM (VALUES
  ('science', 'Biology'), ('science', 'Physics'),
  ('science', 'Earth Science'), ('science', 'Chemistry'),
  ('mathematics', 'Numbers'), ('mathematics', 'Algebra'),
  ('mathematics', 'Geometry & Measurement'),
  ('mathematics', 'Data & Probability')
) AS v(subject_code, name)
JOIN subjects s ON s.code = v.subject_code
ON CONFLICT (subject_id, name) DO NOTHING;

-- One published bank per topic. The questions in a bank are a pool, not a
-- fixed paper; use get_random_topic_questions() when a student starts an exam.
INSERT INTO exams (title, grade, subject_id, topic_id, duration_seconds, published)
SELECT t.name || ' Question Bank', 8, t.subject_id, t.id, 1800, true
FROM topics t
JOIN subjects s ON s.id = t.subject_id
WHERE s.code IN ('science', 'mathematics')
  AND t.name IN (
    'Biology', 'Physics', 'Earth Science', 'Chemistry', 'Numbers', 'Algebra',
    'Geometry & Measurement', 'Data & Probability'
  )
  AND NOT EXISTS (
    SELECT 1 FROM exams e WHERE e.grade = 8 AND e.topic_id = t.id
  );

CREATE TEMP TABLE question_seed (
  topic_name TEXT NOT NULL,
  prompt TEXT NOT NULL,
  option_a TEXT NOT NULL,
  option_b TEXT NOT NULL,
  option_c TEXT NOT NULL,
  option_d TEXT NOT NULL,
  correct_key TEXT NOT NULL CHECK (correct_key IN ('A', 'B', 'C', 'D')),
  PRIMARY KEY (topic_name, prompt)
) ON COMMIT DROP;

INSERT INTO question_seed VALUES
-- Biology
('Biology', 'أي تركيب في الخلية النباتية يقوم بعملية البناء الضوئي؟', 'النواة', 'البلاستيدة الخضراء', 'الغشاء الخلوي', 'الفجوة العصارية', 'B'),
('Biology', 'ما الدور الرئيس للميتوكوندريا في الخلية؟', 'إنتاج الطاقة', 'صنع البروتين فقط', 'تخزين الماء', 'حماية الخلية من الخارج', 'A'),
('Biology', 'أي علاقة يستفيد فيها كائنان حيان معاً؟', 'التطفل', 'الافتراس', 'التكافل', 'التنافس', 'C'),
('Biology', 'أي مما يأتي مثال على مستهلك أولي؟', 'عشب أخضر', 'أرنب يتغذى على النباتات', 'فطر يحلل بقايا النباتات', 'صقر يصطاد فأراً', 'B'),
('Biology', 'إذا انخفض عدد النباتات في نظام بيئي، فما الذي يحدث غالباً للعواشب؟', 'يزداد عددها دائماً', 'ينخفض غذاؤها', 'تتحول إلى محللات', 'لا تتأثر', 'B'),
('Biology', 'أي جزء من النبات يمتص الماء والأملاح من التربة؟', 'الجذر', 'الزهرة', 'الورقة', 'الثمرة', 'A'),
('Biology', 'أي جهاز ينقل الأكسجين والمواد الغذائية إلى خلايا الجسم؟', 'الهضمي', 'العصبي', 'الدوري', 'الهيكلي', 'C'),
('Biology', 'ما التكيف الذي يساعد الجمل على العيش في الصحراء؟', 'زعانف للسباحة', 'فرو كثيف جداً', 'أقدام عريضة تقلل الغوص في الرمل', 'خياشيم للتنفس', 'C'),
('Biology', 'أي مما يأتي من المحللات؟', 'الفطر', 'العشب', 'الغزال', 'النسر', 'A'),
('Biology', 'أي عبارة تصف السلسلة الغذائية بشكل صحيح؟', 'توضح انتقال الطاقة بين الكائنات', 'توضح دورة الماء فقط', 'توضح تغيرات الطقس', 'توضح تركيب الذرة', 'A'),
-- Physics
('Physics', 'ما وحدة قياس القوة في النظام الدولي؟', 'الجول', 'النيوتن', 'الواط', 'الكيلوغرام', 'B'),
('Physics', 'أي تغير في الحركة يحدث عند زيادة القوة المؤثرة في جسم ثابت؟', 'يبقى ساكناً دائماً', 'قد يبدأ في التسارع', 'تقل كتلته', 'تختفي الجاذبية', 'B'),
('Physics', 'أي مادة توصل الكهرباء بصورة جيدة؟', 'النحاس', 'الخشب', 'البلاستيك', 'المطاط', 'A'),
('Physics', 'عند تسخين معظم المواد الصلبة فإنها', 'تتمدد', 'تنكمش دائماً', 'تفقد كتلتها كلها', 'تتحول مباشرة إلى غاز', 'A'),
('Physics', 'ما نوع الطاقة المخزنة في بطارية مشحونة؟', 'ضوئية', 'كيميائية', 'صوتية', 'نووية فقط', 'B'),
('Physics', 'أي أداة تحول الطاقة الكهربائية إلى طاقة ضوئية؟', 'المصباح', 'الترمومتر', 'المغناطيس', 'الميزان', 'A'),
('Physics', 'إذا زادت المسافة التي يقطعها جسم في الزمن نفسه، فإن سرعته', 'تزداد', 'تقل', 'تساوي صفراً', 'لا يمكن أن تتغير', 'A'),
('Physics', 'ما القوة التي تعيق انزلاق صندوق على الأرض؟', 'الجاذبية فقط', 'الاحتكاك', 'المغناطيسية', 'الطفو', 'B'),
('Physics', 'أي مما يلي مثال على انتقال الحرارة بالتوصيل؟', 'تسخن ملعقة معدنية في حساء ساخن', 'دفء الشمس للأرض', 'صعود الهواء الساخن', 'انتشار رائحة العطر', 'A'),
('Physics', 'ما الذي يحدث للصوت عند زيادة سعة الاهتزاز؟', 'يصبح أعلى شدة', 'يختفي', 'تقل سرعته إلى صفر', 'يتحول إلى ضوء', 'A'),
-- Earth Science
('Earth Science', 'أي طبقة من الأرض تتكون أساساً من صخور صلبة وتشكل القارات؟', 'القشرة', 'اللب الداخلي فقط', 'الغلاف الجوي', 'المحيط', 'A'),
('Earth Science', 'ما العملية التي تحول بخار الماء إلى قطرات سائلة؟', 'التبخر', 'التكاثف', 'التجمد', 'الذوبان', 'B'),
('Earth Science', 'أي جهاز يستخدم لقياس درجة الحرارة؟', 'البارومتر', 'الترمومتر', 'الأنيمومتر', 'مقياس الزلازل', 'B'),
('Earth Science', 'ما سبب تعاقب الليل والنهار؟', 'دوران الأرض حول محورها', 'دوران القمر حول الأرض', 'تغير شكل القمر', 'ابتعاد الشمس عن الأرض', 'A'),
('Earth Science', 'أي نوع من الصخور يتكون من تبرد الصهارة؟', 'نارية', 'رسوبية', 'متحولة', 'عضوية فقط', 'A'),
('Earth Science', 'ما الذي يسبب معظم الزلازل؟', 'حركة الصفائح التكتونية', 'سقوط الأمطار', 'دوران الأرض اليومي', 'تغير الفصول', 'A'),
('Earth Science', 'أي مورد طبيعي يعد متجدداً؟', 'ضوء الشمس', 'الفحم', 'النفط', 'الغاز الطبيعي', 'A'),
('Earth Science', 'ما الغاز الأكثر وفرة في الغلاف الجوي للأرض؟', 'الأكسجين', 'النيتروجين', 'ثاني أكسيد الكربون', 'الهيدروجين', 'B'),
('Earth Science', 'أي ظاهرة تحدث عندما يمر القمر بين الأرض والشمس؟', 'خسوف القمر', 'كسوف الشمس', 'المد والجزر فقط', 'الشفق القطبي', 'B'),
('Earth Science', 'أي نوع من السحب يرتبط غالباً بهطول المطر؟', 'سحب ركامية مزنية', 'سحب ريشية فقط', 'ضباب أرضي', 'لا توجد سحب', 'A'),
-- Chemistry
('Chemistry', 'أصغر جزء من العنصر يحتفظ بخصائصه هو', 'الذرة', 'المركب', 'المخلوط', 'الخلية', 'A'),
('Chemistry', 'أي مما يأتي مثال على تغير كيميائي؟', 'انصهار الجليد', 'صدأ الحديد', 'تمزيق الورق', 'تبخر الماء', 'B'),
('Chemistry', 'ما الرقم الهيدروجيني للمادة المتعادلة؟', '0', '7', '10', '14', 'B'),
('Chemistry', 'أي مادة تعد حمضية؟', 'ماء نقي', 'عصير الليمون', 'صابون سائل', 'هيدروكسيد الصوديوم', 'B'),
('Chemistry', 'ماذا يسمى اتحاد عنصرين أو أكثر كيميائياً؟', 'مخلوط', 'مركب', 'محلول فقط', 'ذرة', 'B'),
('Chemistry', 'في المعادلة الكيميائية المتزنة، يكون عدد الذرات', 'متساوياً قبل التفاعل وبعده', 'أكبر دائماً في النواتج', 'أقل دائماً في المتفاعلات', 'غير مهم', 'A'),
('Chemistry', 'أي خاصية يمكن استخدامها لفصل الرمل عن الماء؟', 'الترشيح', 'الاحتراق', 'التجمد فقط', 'التعادل', 'A'),
('Chemistry', 'ما الرمز الكيميائي لعنصر الأكسجين؟', 'Ox', 'O', 'Og', 'Oc', 'B'),
('Chemistry', 'أي حالة من حالات المادة لها حجم ثابت وشكل غير ثابت؟', 'الصلبة', 'السائلة', 'الغازية', 'البلازما فقط', 'B'),
('Chemistry', 'عند إذابة السكر في الماء يتكون', 'مركب جديد', 'محلول', 'عنصر', 'غاز', 'B'),
-- Numbers
('Numbers', 'أي كسر يساوي 0.75؟', '1/4', '3/4', '2/3', '4/3', 'B'),
('Numbers', 'أي عدد أكبر؟', '0.62', '3/5', '0.59', '1/2', 'A'),
('Numbers', 'ما ناتج 3/4 - 1/6؟', '5/12', '1/2', '7/10', '2/12', 'A'),
('Numbers', 'ما القيمة العشرية للكسر 7/10؟', '0.07', '0.7', '7.0', '0.17', 'B'),
('Numbers', 'ما ناتج 25% من 80؟', '5', '20', '25', '40', 'B'),
('Numbers', 'أي من الآتي عدد أولي؟', '21', '27', '29', '35', 'C'),
('Numbers', 'ما ناتج 2^3؟', '5', '6', '8', '9', 'C'),
('Numbers', 'إذا كان 3/5 من عدد يساوي 24، فما العدد؟', '30', '36', '40', '45', 'C'),
('Numbers', 'ما العامل المشترك الأكبر للعددين 12 و18؟', '3', '6', '9', '36', 'B'),
('Numbers', 'أي ترتيب صحيح من الأصغر إلى الأكبر؟', '0.4، 3/8، 0.45', '3/8، 0.4، 0.45', '0.45، 0.4، 3/8', '0.4، 0.45، 3/8', 'B'),
-- Algebra
('Algebra', 'إذا كان x + 7 = 15، فما قيمة x؟', '6', '7', '8', '22', 'C'),
('Algebra', 'بسط التعبير 3x + 2x.', '5x', '6x', '5x²', 'x', 'A'),
('Algebra', 'إذا كان y = 2x + 1 و x = 4، فما قيمة y؟', '5', '8', '9', '10', 'C'),
('Algebra', 'حل المعادلة 4x = 28.', '6', '7', '8', '24', 'B'),
('Algebra', 'ما ناتج (2x + 3) + (x - 5)؟', '3x - 2', '3x + 8', 'x - 2', '2x - 2', 'A'),
('Algebra', 'إذا كان a = 5 و b = -4، فما قيمة 3a + 5b؟', '-5', '5', '35', '-35', 'A'),
('Algebra', 'أي زوج مرتب يحقق x + y = 7 و x - y = 1؟', '(3, 4)', '(4, 3)', '(5, 2)', '(2, 5)', 'B'),
('Algebra', 'ما حل المتباينة x + 4 ≤ 20؟', 'x ≤ 16', 'x ≥ 16', 'x < 24', 'x > 24', 'A'),
('Algebra', 'إذا كان h = 5t² و t = 3، فما قيمة h؟', '15', '30', '45', '90', 'C'),
('Algebra', 'ما التعبير المكافئ لـ 2(x + 3)؟', '2x + 3', '2x + 6', 'x + 6', '2x² + 6', 'B'),
-- Geometry & Measurement
('Geometry & Measurement', 'ما مجموع قياسات زوايا المثلث؟', '90°', '180°', '270°', '360°', 'B'),
('Geometry & Measurement', 'مستطيل طوله 8 سم وعرضه 5 سم. ما مساحته؟', '13 سم²', '26 سم²', '40 سم²', '80 سم²', 'C'),
('Geometry & Measurement', 'مربع محيطه 24 سم. ما طول ضلعه؟', '4 سم', '6 سم', '8 سم', '12 سم', 'B'),
('Geometry & Measurement', 'أي شكل له أربعة أضلاع متساوية وأربع زوايا قائمة؟', 'مستطيل', 'معين', 'مربع', 'متوازي أضلاع', 'C'),
('Geometry & Measurement', 'ما حجم مكعب طول حرفه 3 سم؟', '9 سم³', '18 سم³', '27 سم³', '36 سم³', 'C'),
('Geometry & Measurement', 'زاويتان متكاملتان، قياس إحداهما 65°. ما قياس الأخرى؟', '25°', '65°', '105°', '115°', 'D'),
('Geometry & Measurement', 'كم سنتيمتراً في 2.5 متر؟', '25', '250', '2500', '0.25', 'B'),
('Geometry & Measurement', 'ما مساحة مثلث قاعدته 10 سم وارتفاعه 6 سم؟', '16 سم²', '30 سم²', '60 سم²', '80 سم²', 'B'),
('Geometry & Measurement', 'أي أداة أنسب لقياس طول قلم؟', 'ميزان حرارة', 'مسطرة', 'ساعة توقيت', 'مخبار مدرج', 'B'),
('Geometry & Measurement', 'دائرة نصف قطرها 4 سم. ما قطرها؟', '2 سم', '4 سم', '8 سم', '16 سم', 'C'),
-- Data & Probability
('Data & Probability', 'ما المتوسط الحسابي للأعداد 2، 4، 6، 8؟', '4', '5', '6', '20', 'B'),
('Data & Probability', 'ما المنوال للقيم 3، 5، 5، 7، 8؟', '3', '5', '6', '7', 'B'),
('Data & Probability', 'ما احتمال الحصول على صورة عند رمي قطعة نقدية عادلة؟', '0', '1/4', '1/2', '1', 'C'),
('Data & Probability', 'كيس فيه 3 كرات حمراء و2 زرقاء. ما احتمال سحب كرة زرقاء؟', '2/3', '2/5', '3/5', '1/5', 'B'),
('Data & Probability', 'ما الوسيط للقيم 1، 3، 5، 7، 9؟', '3', '4', '5', '7', 'C'),
('Data & Probability', 'أي تمثيل مناسب لمقارنة أعداد الطلاب في عدة صفوف؟', 'مخطط أعمدة', 'خريطة طقس', 'معادلة كيميائية', 'سلسلة غذائية', 'A'),
('Data & Probability', 'إذا كان احتمال حدث ما يساوي 1، فإن الحدث', 'مستحيل', 'مؤكد', 'نادر فقط', 'له احتمال سالب', 'B'),
('Data & Probability', 'ما مدى البيانات 4، 6، 9، 11؟', '5', '6', '7', '11', 'C'),
('Data & Probability', 'عند رمي نرد عادل، ما احتمال الحصول على عدد زوجي؟', '1/6', '1/3', '1/2', '2/3', 'C'),
('Data & Probability', 'في مخطط دائري يمثل 25% من الطلاب، ما الكسر المكافئ؟', '1/2', '1/3', '1/4', '3/4', 'C');

-- Re-running this migration is safe: an existing prompt in the same bank is
-- left unchanged. Positions are assigned per bank.
WITH numbered AS (
  SELECT
    e.id AS exam_id,
    q.*,
    row_number() OVER (PARTITION BY e.id ORDER BY q.prompt) - 1 AS position
  FROM question_seed q
  JOIN topics t ON t.name = q.topic_name
  JOIN exams e ON e.topic_id = t.id AND e.grade = 8
)
INSERT INTO questions (exam_id, question_type, prompt, points, position, metadata)
SELECT
  exam_id,
  'single_choice',
  prompt,
  1,
  position,
  jsonb_build_object('correct_option_key', correct_key)
FROM numbered n
WHERE NOT EXISTS (
  SELECT 1 FROM questions q WHERE q.exam_id = n.exam_id AND q.prompt = n.prompt
);

INSERT INTO question_options (question_id, option_key, option_text, position)
SELECT q.id, option_data.option_key, option_data.option_text, option_data.position
FROM questions q
JOIN exams e ON e.id = q.exam_id AND e.grade = 8
JOIN topics t ON t.id = e.topic_id
JOIN question_seed s ON s.topic_name = t.name AND s.prompt = q.prompt
CROSS JOIN LATERAL (
  VALUES
    ('A', s.option_a, 0), ('B', s.option_b, 1),
    ('C', s.option_c, 2), ('D', s.option_d, 3)
) AS option_data(option_key, option_text, position)
ON CONFLICT (question_id, option_key) DO NOTHING;

-- Returns a new random five-question set every time it is called.
CREATE OR REPLACE FUNCTION get_random_topic_questions(
  p_topic_id BIGINT,
  p_question_count INTEGER DEFAULT 5
)
RETURNS TABLE (
  question_id BIGINT,
  question_type question_type,
  prompt TEXT,
  description TEXT,
  image_url TEXT,
  points NUMERIC,
  metadata JSONB,
  options JSONB
)
LANGUAGE sql
VOLATILE
AS $$
  SELECT q.id, q.question_type, q.prompt, q.description, q.image_url,
         q.points, q.metadata,
         COALESCE(
           jsonb_agg(
             jsonb_build_object('id', o.id, 'key', o.option_key,
                                'text', o.option_text, 'image_url', o.image_url)
             ORDER BY o.position
           ) FILTER (WHERE o.id IS NOT NULL),
           '[]'::jsonb
         ) AS options
  FROM (
    SELECT q.*
    FROM questions q
    JOIN exams e ON e.id = q.exam_id
    WHERE e.topic_id = p_topic_id AND e.grade = 8 AND e.published
    ORDER BY random()
    LIMIT GREATEST(p_question_count, 0)
  ) q
  LEFT JOIN question_options o ON o.question_id = q.id
  GROUP BY q.id, q.question_type, q.prompt, q.description, q.image_url,
           q.points, q.metadata;
$$;

-- The comprehensive Grade 8 exam takes five random questions from *each*
-- published Grade 8 topic bank. With the eight topics currently shown in the
-- app this returns 40 questions; add four more topic banks to make it 60.
CREATE OR REPLACE FUNCTION get_random_full_exam_questions(
  p_grade SMALLINT DEFAULT 8,
  p_questions_per_topic INTEGER DEFAULT 5
)
RETURNS TABLE (
  topic_id BIGINT,
  topic_name TEXT,
  question_id BIGINT,
  question_type question_type,
  prompt TEXT,
  points NUMERIC,
  metadata JSONB,
  options JSONB
)
LANGUAGE sql
VOLATILE
AS $$
  WITH ranked AS (
    SELECT
      t.id AS topic_id, t.name AS topic_name, q.*,
      row_number() OVER (PARTITION BY t.id ORDER BY random()) AS random_rank
    FROM topics t
    JOIN exams e ON e.topic_id = t.id
    JOIN questions q ON q.exam_id = e.id
    WHERE e.grade = p_grade AND e.published
  ), selected AS (
    SELECT * FROM ranked WHERE random_rank <= GREATEST(p_questions_per_topic, 0)
  )
  SELECT s.topic_id, s.topic_name, s.id, s.question_type, s.prompt,
         s.points, s.metadata,
         COALESCE(
           jsonb_agg(
             jsonb_build_object('id', o.id, 'key', o.option_key,
                                'text', o.option_text, 'image_url', o.image_url)
             ORDER BY o.position
           ) FILTER (WHERE o.id IS NOT NULL),
           '[]'::jsonb
         ) AS options
  FROM selected s
  LEFT JOIN question_options o ON o.question_id = s.id
  GROUP BY s.topic_id, s.topic_name, s.id, s.question_type, s.prompt,
           s.points, s.metadata
  ORDER BY s.topic_name, random();
$$;

COMMIT;
