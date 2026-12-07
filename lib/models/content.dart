// Data models for the course content file. Loaded from JSON by ContentRepository.

class Section {
  final String heading;
  final String body;
  const Section({required this.heading, required this.body});

  factory Section.fromJson(Map<String, dynamic> json) => Section(
        heading: json['heading'] as String,
        body: json['body'] as String,
      );
}

class Chapter {
  final String id;
  final String title;
  final String summary;
  final List<Section> sections;
  const Chapter({
    required this.id,
    required this.title,
    required this.summary,
    required this.sections,
  });

  factory Chapter.fromJson(Map<String, dynamic> json) => Chapter(
        id: json['id'] as String,
        title: json['title'] as String,
        summary: json['summary'] as String,
        sections: (json['sections'] as List)
            .map((s) => Section.fromJson(s as Map<String, dynamic>))
            .toList(),
      );
}

class QuizQuestion {
  final String question;
  final List<String> options;
  final int answer; // index into options
  const QuizQuestion({
    required this.question,
    required this.options,
    required this.answer,
  });

  factory QuizQuestion.fromJson(Map<String, dynamic> json) => QuizQuestion(
        question: json['question'] as String,
        options: (json['options'] as List).cast<String>(),
        answer: json['answer'] as int,
      );
}

class Quiz {
  final String title;
  final List<QuizQuestion> questions;
  const Quiz({required this.title, required this.questions});

  factory Quiz.fromJson(Map<String, dynamic> json) => Quiz(
        title: json['title'] as String,
        questions: (json['questions'] as List)
            .map((q) => QuizQuestion.fromJson(q as Map<String, dynamic>))
            .toList(),
      );
}

class CourseContent {
  final List<Chapter> chapters;
  final Quiz finalTest;
  const CourseContent({required this.chapters, required this.finalTest});

  factory CourseContent.fromJson(Map<String, dynamic> json) => CourseContent(
        chapters: (json['chapters'] as List)
            .map((c) => Chapter.fromJson(c as Map<String, dynamic>))
            .toList(),
        finalTest: Quiz.fromJson(json['finalTest'] as Map<String, dynamic>),
      );
}
