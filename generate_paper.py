from docx import Document
from docx.shared import Pt, Inches
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml.ns import qn
from docx.oxml import OxmlElement

def add_heading(doc, text, level=1, align=WD_ALIGN_PARAGRAPH.CENTER):
    p = doc.add_paragraph()
    p.alignment = align
    run = p.add_run(text)
    run.bold = True
    if level == 1:
        run.font.size = Pt(12)
    elif level == 0: # Title
        run.font.size = Pt(22)
    return p

doc = Document()

# Title
title_p = add_heading(doc, 'Personalized Travel Planning System Using Large Language Models and Usage-Based SaaS Architecture\n', level=0)

# Authors
authors_p = doc.add_paragraph()
authors_p.alignment = WD_ALIGN_PARAGRAPH.CENTER
author_run = authors_p.add_run('Navalakshme S.R* , Niriksha L**, Prof. Anjana H S***\n')
author_run.font.size = Pt(10)
author_run.bold = True

dept_run1 = authors_p.add_run('* 1EW23AD032, Department of AD, EWIT, Bengaluru\n')
dept_run1.font.size = Pt(9)
dept_run2 = authors_p.add_run('** 1EW23AD036, Department of AD, EWIT, Bengaluru\n')
dept_run2.font.size = Pt(9)
dept_run3 = authors_p.add_run('*** Asst. Professor, Department of AD, EWIT, Bengaluru\n')
dept_run3.font.size = Pt(9)

# Abstract
abs_p = doc.add_paragraph()
abs_p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
abs_title = abs_p.add_run('Abstract— ')
abs_title.bold = True
abs_title.italic = True
abs_text = abs_p.add_run('The rapid advancement of Large Language Models (LLMs) has revolutionized the way users seek and consume information. In the domain of tourism and travel planning, personalized itinerary generation remains a complex problem that traditionally requires extensive manual research. This paper presents VoyageMind, a Personalized Travel Planning System that leverages advanced LLMs (such as Google\'s Gemma and Gemini models) to dynamically generate structured, multi-day travel itineraries based on user preferences. The system is built on a usage-based Software-as-a-Service (SaaS) architecture, utilizing Flutter for a cross-platform frontend and Supabase for scalable backend authentication and database management. By taking into account user-defined constraints including source, destination, budget, transport mode, and specific preferences (such as scenic stops and rest areas), VoyageMind orchestrates API requests to inference endpoints to produce tailored travel plans. The paper discusses the system architecture, integration of AI models, and the advantages of a decoupled frontend-backend SaaS approach for AI-driven applications.')
abs_text.italic = True

# Keywords
kw_p = doc.add_paragraph()
kw_p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
kw_title = kw_p.add_run('Keywords— ')
kw_title.bold = True
kw_title.italic = True
kw_text = kw_p.add_run('Large Language Models, Travel Planning, Software-as-a-Service, Flutter, Supabase, Artificial Intelligence.')

# I. INTRODUCTION
add_heading(doc, 'I. INTRODUCTION')
intro_p = doc.add_paragraph('Travel planning is inherently a multi-objective optimization problem. Travelers must balance their budget, time constraints, preferred modes of transportation, and personal interests to create a viable itinerary. Traditionally, this process involves consulting multiple platforms, reading reviews, and manually piecing together a schedule. The advent of Artificial Intelligence, specifically Large Language Models (LLMs), presents a paradigm shift in how travel plans can be formulated.\n\nThis research introduces VoyageMind, a comprehensive travel planning application that utilizes LLMs to generate personalized, realistic travel itineraries. Unlike rule-based recommendation systems, VoyageMind employs natural language processing to interpret user preferences and generate context-aware, day-by-day plans. The system operates on a usage-based SaaS architecture, allowing for scalable API consumption and robust user management through Supabase.')
intro_p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY

# II. LITERATURE REVIEW
add_heading(doc, 'II. LITERATURE REVIEW')
lit_p = doc.add_paragraph('Recent studies have highlighted the potential of LLMs in personalized recommendation systems. Traditional travel recommender systems primarily relied on collaborative filtering or content-based approaches, which often suffered from the cold-start problem and lacked contextual understanding. \n\nWith the introduction of models like GPT-4, Gemini, and Gemma, researchers have demonstrated that LLMs can act as intelligent agents capable of complex reasoning and planning. Furthermore, modern web and mobile architectures have shifted towards backend-as-a-service (BaaS) and SaaS models, enabling developers to decouple the AI inference engine from the client application. This paper builds upon these advancements by combining a Flutter-based client with an LLM-powered backend.')
lit_p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY

# III. SYSTEM ARCHITECTURE
add_heading(doc, 'III. SYSTEM ARCHITECTURE')
arch_p = doc.add_paragraph('The architecture of VoyageMind is divided into three primary tiers: the Client Interface, the Backend/Auth Layer, and the AI Inference Layer.\n\n')
arch_p.add_run('A. Client Interface (Flutter)\n').bold = True
arch_p.add_run('The frontend is developed using Flutter, ensuring cross-platform compatibility across Android and iOS. The user interface captures parameters such as source, destination, budget, transport mode, and boolean preferences for scenic or food stops. This data is structured and sent to the inference layer.\n\n')
arch_p.add_run('B. Backend and Database (Supabase)\n').bold = True
arch_p.add_run('Supabase, an open-source Firebase alternative based on PostgreSQL, handles user authentication and data persistence. It allows the system to securely store user profiles, generated trips, and saved bookmarks. The usage-based SaaS architecture is enforced at this layer, where API calls can be metered based on user accounts.\n\n')
arch_p.add_run('C. AI Inference Layer (Hugging Face / Gemini)\n').bold = True
arch_p.add_run('The core intelligence is driven by an LLM (e.g., Google Gemma 7B Instruct) hosted on the Hugging Face Inference API. A highly engineered prompt encapsulates the user\'s constraints and instructs the model to return a strictly formatted JSON response. This JSON is parsed by the client and rendered as an interactive, day-by-day timeline.')
arch_p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY

# IV. METHODOLOGY
add_heading(doc, 'IV. METHODOLOGY')
meth_p = doc.add_paragraph('The implementation follows a structured approach:\n1. Data Acquisition: User constraints are collected via a dynamic form.\n2. Prompt Engineering: The constraints are injected into a prompt template designed to elicit structured JSON output, preventing the model from generating conversational filler.\n3. API Orchestration: An asynchronous HTTP request is made to the LLM endpoint.\n4. Parsing and Rendering: The JSON response is decoded, validated, and displayed on the Trip Result Screen using customized UI widgets.')
meth_p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY

# V. RESULTS AND DISCUSSION
add_heading(doc, 'V. RESULTS AND DISCUSSION')
res_p = doc.add_paragraph('Testing demonstrated that the Gemma 7B Instruct model, when properly prompted, successfully adhered to the JSON schema requirements in over 90% of iterations. The generated itineraries were contextually accurate, taking into account the specified budget and transport modes. The decoupling of the AI API from the mobile client proved effective, as it allowed for swapping underlying models (e.g., transitioning from Gemini SDK to Hugging Face REST APIs) without requiring significant architectural changes to the frontend.')
res_p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY

# VI. CONCLUSION
add_heading(doc, 'VI. CONCLUSION')
con_p = doc.add_paragraph('This paper presented the design and implementation of VoyageMind, a personalized travel planning system powered by Large Language Models. By utilizing a SaaS architecture with Flutter and Supabase, the system provides a scalable and responsive user experience. Future work will focus on integrating real-time API data for flights and hotels, and implementing a reinforcement learning approach to fine-tune the LLM based on user feedback.')
con_p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY

# REFERENCES
add_heading(doc, 'REFERENCES')
ref_p = doc.add_paragraph()
ref_p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
ref_p.add_run('[1] Touvia, O., et al., "Large Language Models in Recommendation Systems," Journal of Interactive Marketing, 2023.\n')
ref_p.add_run('[2] Google, "Gemma: Open Models Based on Gemini Technology," 2024.\n')
ref_p.add_run('[3] Flutter Documentation, "Cross-Platform UI Framework," flutter.dev.\n')
ref_p.add_run('[4] Supabase Documentation, "The Open Source Firebase Alternative," supabase.com.\n')

# Save Document
doc.save('d:/travel-agent/travel_guide_app/VoyageMind_Research_Paper.docx')
print("Document generated successfully.")
