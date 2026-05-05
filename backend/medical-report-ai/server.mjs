import 'dotenv/config';
import express from 'express';
import cors from 'cors';
import OpenAI from 'openai';
import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const app = express();
const port = Number(process.env.PORT || 8080);
const allowedOrigin = process.env.ALLOWED_ORIGIN || '*';
const openaiModel = process.env.OPENAI_MODEL || 'gpt-5.2';
const __dirname = path.dirname(fileURLToPath(import.meta.url));
const insuranceStatePath = path.join(__dirname, '..', 'insurance-api', 'data.json');

if (!process.env.OPENAI_API_KEY) {
  console.warn('OPENAI_API_KEY is not set. The AI endpoint will fail until it is configured.');
}

const client = new OpenAI({
  apiKey: process.env.OPENAI_API_KEY,
});

app.use(
  cors({
    origin: allowedOrigin === '*' ? true : allowedOrigin,
  }),
);
app.use(express.json({ limit: '20mb' }));

async function ensureInsuranceState() {
  try {
    await fs.access(insuranceStatePath);
  } catch {
    await fs.mkdir(path.dirname(insuranceStatePath), { recursive: true });
    await fs.writeFile(
      insuranceStatePath,
      JSON.stringify(
        {
          policies: [],
          claims: [],
          documents: [],
          alerts: [],
          updatedAt: new Date().toISOString(),
        },
        null,
        2,
      ),
      'utf8',
    );
  }
}

async function readInsuranceState() {
  await ensureInsuranceState();
  const raw = await fs.readFile(insuranceStatePath, 'utf8');
  const parsed = JSON.parse(raw);
  return {
    policies: Array.isArray(parsed.policies) ? parsed.policies : [],
    claims: Array.isArray(parsed.claims) ? parsed.claims : [],
    documents: Array.isArray(parsed.documents) ? parsed.documents : [],
    alerts: Array.isArray(parsed.alerts) ? parsed.alerts : [],
    updatedAt: parsed.updatedAt || new Date().toISOString(),
  };
}

async function writeInsuranceState(data) {
  await ensureInsuranceState();
  await fs.writeFile(
    insuranceStatePath,
    JSON.stringify(
      {
        policies: Array.isArray(data.policies) ? data.policies : [],
        claims: Array.isArray(data.claims) ? data.claims : [],
        documents: Array.isArray(data.documents) ? data.documents : [],
        alerts: Array.isArray(data.alerts) ? data.alerts : [],
        updatedAt: new Date().toISOString(),
      },
      null,
      2,
    ),
    'utf8',
  );
}

app.get('/health', (_req, res) => {
  res.json({
    ok: true,
    service: 'medical-report-ai-backend',
    model: openaiModel,
    time: new Date().toISOString(),
  });
});

app.get('/api/insurance/health', async (_req, res) => {
  const state = await readInsuranceState();
  res.json({
    ok: true,
    service: 'insurance-backend',
    counts: {
      policies: state.policies.length,
      claims: state.claims.length,
      documents: state.documents.length,
      alerts: state.alerts.length,
    },
    updatedAt: state.updatedAt,
  });
});

app.get('/api/insurance/state', async (_req, res) => {
  try {
    const state = await readInsuranceState();
    res.json({
      ok: true,
      data: state,
    });
  } catch (error) {
    res.status(500).json({
      error: error?.message || 'Failed to read insurance state.',
    });
  }
});

app.put('/api/insurance/state', async (req, res) => {
  try {
    const policies = Array.isArray(req.body?.policies) ? req.body.policies : [];
    const claims = Array.isArray(req.body?.claims) ? req.body.claims : [];
    const documents = Array.isArray(req.body?.documents) ? req.body.documents : [];
    const alerts = Array.isArray(req.body?.alerts) ? req.body.alerts : [];

    await writeInsuranceState({
      policies,
      claims,
      documents,
      alerts,
    });

    const state = await readInsuranceState();
    res.json({
      ok: true,
      data: state,
    });
  } catch (error) {
    console.error('insurance-state-save failed', error);
    res.status(500).json({
      error: error?.message || 'Failed to save insurance state.',
    });
  }
});

app.post('/medical-report-analysis', async (req, res) => {
  try {
    const reportText = (req.body?.report_text || '').toString().trim();
    const fileName = (req.body?.file_name || 'Medical Report').toString().trim();
    const previousReports = Array.isArray(req.body?.previous_reports) ? req.body.previous_reports : [];
    const imageBase64 = (req.body?.image_base64 || '').toString().trim();
    const mimeType = (req.body?.mime_type || 'image/jpeg').toString().trim();

    if (!reportText && !imageBase64) {
      return res.status(400).json({
        error: 'Either report_text or image_base64 is required.',
      });
    }

    const instructions =
      'You are a medical report explanation assistant. ' +
      'You explain uploaded medical reports in plain language for patients. ' +
      'You must not claim to diagnose. ' +
      'You must not invent values or findings. ' +
      'If the report is unclear, say so clearly. ' +
      'Always produce concise, structured output suitable for a healthcare app. ' +
      'If previous reports are supplied, compare the current report with them and identify meaningful changes or abnormal trends over time. ' +
      'Supported types include lab, ecg, imaging, prescription, consultation, and unknown.';

    const userContent = [
      {
        type: 'input_text',
        text:
          `Analyze this uploaded medical report.\n\n` +
          `File name: ${fileName}\n\n` +
          `Extracted report text:\n${reportText || 'No extracted text was available.'}\n\n` +
          `Previous reports for comparison:\n${JSON.stringify(previousReports, null, 2)}\n\n` +
          'Return a plain-language explanation for the patient. ' +
          'Identify report type, findings, abnormal items if any, a comparison summary against earlier reports if possible, abnormal trend highlights, suggested next steps, questions to ask a doctor, and a safety note.',
      },
    ];

    if (imageBase64) {
      userContent.push({
        type: 'input_image',
        image_url: `data:${mimeType};base64,${imageBase64}`,
      });
    }

    const response = await client.responses.create({
      model: openaiModel,
      instructions,
      input: [
        {
          role: 'user',
          content: userContent,
        },
      ],
      text: {
        format: {
          type: 'json_schema',
          name: 'medical_report_analysis',
          strict: true,
          schema: {
            type: 'object',
            additionalProperties: false,
            required: [
              'report_type',
              'summary',
              'findings',
              'abnormal_items',
              'comparison_summary',
              'trend_highlights',
              'recommendations',
              'doctor_questions',
              'safety_note',
            ],
            properties: {
              report_type: {
                type: 'string',
                enum: ['lab', 'ecg', 'imaging', 'prescription', 'consultation', 'unknown'],
              },
              summary: {
                type: 'string',
              },
              findings: {
                type: 'array',
                items: {
                  type: 'string',
                },
              },
              abnormal_items: {
                type: 'array',
                items: {
                  type: 'object',
                  additionalProperties: false,
                  required: ['name', 'value', 'unit', 'status', 'meaning'],
                  properties: {
                    name: { type: 'string' },
                    value: { type: 'string' },
                    unit: { type: 'string' },
                    status: { type: 'string' },
                    meaning: { type: 'string' },
                  },
                },
              },
              comparison_summary: {
                type: 'string',
              },
              trend_highlights: {
                type: 'array',
                items: {
                  type: 'string',
                },
              },
              recommendations: {
                type: 'array',
                items: {
                  type: 'string',
                },
              },
              doctor_questions: {
                type: 'array',
                items: {
                  type: 'string',
                },
              },
              safety_note: {
                type: 'string',
              },
            },
          },
        },
      },
    });

    const outputText = response.output_text || '{}';
    const data = JSON.parse(outputText);

    return res.json({
      ok: true,
      data,
      model: openaiModel,
    });
  } catch (error) {
    console.error('medical-report-analysis failed', error);
    return res.status(500).json({
      error: error?.message || 'Unknown AI analysis error.',
    });
  }
});

app.post('/health-analysis', async (req, res) => {
  try {
    const input = req.body?.input ?? {};
    const ruleBasedResult = req.body?.rule_based_result ?? {};

    const response = await client.responses.create({
      model: openaiModel,
      instructions:
        'You are a safe health analysis assistant inside a consumer health app. ' +
        'Use the provided structured data and the provided rule-based seed result to create a non-diagnostic health summary. ' +
        'Do not diagnose. Do not overstate risk. Do not invent data. ' +
        'Always include this exact disclaimer: "This is not medical advice. Please consult a healthcare professional."',
      input: [
        {
          role: 'user',
          content: [
            {
              type: 'input_text',
              text:
                `Structured health input:\n${JSON.stringify(input, null, 2)}\n\n` +
                `Rule-based seed result:\n${JSON.stringify(ruleBasedResult, null, 2)}\n\n` +
                'Refine this into a friendly and safe hybrid health analysis response for app display.',
            },
          ],
        },
      ],
      text: {
        format: {
          type: 'json_schema',
          name: 'hybrid_health_analysis',
          strict: true,
          schema: {
            type: 'object',
            additionalProperties: false,
            required: [
              'health_score',
              'summary',
              'current_health_status',
              'risk_prediction',
              'lifestyle_suggestions',
              'doctor_suggestions',
              'trend_insights',
              'weekly_plan',
              'disclaimer',
            ],
            properties: {
              health_score: { type: 'integer' },
              summary: { type: 'string' },
              current_health_status: {
                type: 'array',
                items: { type: 'string' },
              },
              risk_prediction: {
                type: 'array',
                items: {
                  type: 'object',
                  additionalProperties: false,
                  required: ['name', 'level', 'reason'],
                  properties: {
                    name: { type: 'string' },
                    level: { type: 'string', enum: ['Low', 'Medium', 'High'] },
                    reason: { type: 'string' },
                  },
                },
              },
              lifestyle_suggestions: {
                type: 'array',
                items: { type: 'string' },
              },
              doctor_suggestions: {
                type: 'array',
                items: { type: 'string' },
              },
              trend_insights: {
                type: 'array',
                items: { type: 'string' },
              },
              weekly_plan: {
                type: 'object',
                additionalProperties: false,
                required: ['diet', 'exercise', 'sleep'],
                properties: {
                  diet: { type: 'array', items: { type: 'string' } },
                  exercise: { type: 'array', items: { type: 'string' } },
                  sleep: { type: 'array', items: { type: 'string' } },
                },
              },
              disclaimer: { type: 'string' },
            },
          },
        },
      },
    });

    const outputText = response.output_text || '{}';
    const data = JSON.parse(outputText);
    return res.json({ ok: true, data, model: openaiModel });
  } catch (error) {
    console.error('health-analysis failed', error);
    return res.status(500).json({
      error: error?.message || 'Unknown health analysis error.',
    });
  }
});

app.post('/health-analysis/chat', async (req, res) => {
  try {
    const input = req.body?.input ?? {};
    const question = (req.body?.question || '').toString().trim();
    const analysisContext = req.body?.analysis_context ?? {};

    if (!question) {
      return res.status(400).json({ error: 'question is required.' });
    }

    const response = await client.responses.create({
      model: openaiModel,
      instructions:
        'You are a safe health chat assistant. Answer the user using their structured health data and current analysis context. ' +
        'Stay non-diagnostic, personalized, and practical. ' +
        'Always include this exact disclaimer: "This is not medical advice. Please consult a healthcare professional."',
      input: [
        {
          role: 'user',
          content: [
            {
              type: 'input_text',
              text:
                `Structured health input:\n${JSON.stringify(input, null, 2)}\n\n` +
                `Current analysis context:\n${JSON.stringify(analysisContext, null, 2)}\n\n` +
                `User question:\n${question}`,
            },
          ],
        },
      ],
      text: {
        format: {
          type: 'json_schema',
          name: 'health_chat_reply',
          strict: true,
          schema: {
            type: 'object',
            additionalProperties: false,
            required: ['answer', 'related_points', 'disclaimer'],
            properties: {
              answer: { type: 'string' },
              related_points: { type: 'array', items: { type: 'string' } },
              disclaimer: { type: 'string' },
            },
          },
        },
      },
    });

    const outputText = response.output_text || '{}';
    const data = JSON.parse(outputText);
    return res.json({ ok: true, data, model: openaiModel });
  } catch (error) {
    console.error('health-analysis-chat failed', error);
    return res.status(500).json({
      error: error?.message || 'Unknown health chat error.',
    });
  }
});

app.listen(port, () => {
  console.log(`medical-report-ai-backend listening on http://localhost:${port}`);
});
