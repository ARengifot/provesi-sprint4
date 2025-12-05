/**
 * Tracking Service - ASR-S4-2 (Latency) & ASR-S4-3 (Security)
 * 
 * Implements cache-aside pattern:
 * - GET: Try Redis first → if miss, query DynamoDB → set Redis with TTL 60s
 * - POST: Write to DynamoDB → set Redis cache
 * 
 * Environment Variables:
 *   - TRACKING_TABLE: DynamoDB table name (default: "tracking")
 *   - AWS_REGION: AWS region (default: "us-east-1")
 *   - REDIS_ENDPOINT: Redis endpoint hostname (default: "localhost")
 *   - REDIS_PORT: Redis port (default: 6379)
 *   - PORT: HTTP server port (default: 8080)
 */

require('dotenv').config();

const express = require('express');
const AWS = require('aws-sdk');
const Redis = require('ioredis');
const { v4: uuidv4 } = require('uuid');

// Configuration from environment variables
const TRACKING_TABLE = process.env.TRACKING_TABLE || 'tracking';
const AWS_REGION = process.env.AWS_REGION || 'us-east-1';
const REDIS_ENDPOINT = process.env.REDIS_ENDPOINT || 'localhost';
const REDIS_PORT = parseInt(process.env.REDIS_PORT || '6379', 10);
const PORT = parseInt(process.env.PORT || '8080', 10);
const REDIS_TTL = 60; // seconds

// Initialize AWS SDK
AWS.config.update({
  region: AWS_REGION,
  maxRetries: 3,
  httpOptions: { timeout: 5000 }
});

const dynamodb = new AWS.DynamoDB.DocumentClient({
  convertEmptyValues: true,
  maxRetries: 3
});

// Initialize Redis client with connection options
const redis = new Redis({
  host: REDIS_ENDPOINT,
  port: REDIS_PORT,
  retryStrategy: (times) => Math.min(times * 50, 2000),
  maxRetriesPerRequest: 3,
  enableReadyCheck: false,
  enableOfflineQueue: false
});

// Event handlers for Redis
redis.on('error', (err) => {
  console.error('[Redis] Connection error:', err.message);
});

redis.on('connect', () => {
  console.log('[Redis] Connected successfully');
});

redis.on('reconnecting', () => {
  console.log('[Redis] Reconnecting...');
});

// Initialize Express app
const app = express();
app.use(express.json());

// Middleware to log requests
app.use((req, res, next) => {
  const timestamp = new Date().toISOString();
  console.log(`[${timestamp}] ${req.method} ${req.path}`);
  next();
});

// Health check endpoint
app.get('/health', (req, res) => {
  res.json({
    status: 'ok',
    service: 'tracking-service',
    timestamp: new Date().toISOString()
  });
});

/**
 * GET /track/:id
 * Retrieve tracking record using cache-aside pattern
 * - Try Redis first (cache hit)
 * - If miss, query DynamoDB (cache miss)
 * - Set Redis cache with TTL
 */
app.get('/track/:id', async (req, res) => {
  const { id } = req.params;
  const startTime = Date.now();

  try {
    // Step 1: Try Redis first
    console.log(`[GET /track/${id}] Attempting Redis cache lookup...`);
    let record = await redis.get(`track:${id}`);

    if (record) {
      const cacheTime = Date.now() - startTime;
      console.log(`[GET /track/${id}] Redis HIT (${cacheTime}ms)`);
      return res.json({
        success: true,
        source: 'cache',
        data: JSON.parse(record),
        responseTime: cacheTime
      });
    }

    // Step 2: Cache miss - Query DynamoDB
    console.log(`[GET /track/${id}] Redis miss, querying DynamoDB...`);
    const params = {
      TableName: TRACKING_TABLE,
      Key: { id }
    };

    const result = await dynamodb.get(params).promise();
    const dbTime = Date.now() - startTime;

    if (!result.Item) {
      console.log(`[GET /track/${id}] Record not found in DynamoDB (${dbTime}ms)`);
      return res.status(404).json({
        success: false,
        error: 'Record not found',
        responseTime: dbTime
      });
    }

    // Step 3: Set Redis cache with TTL
    console.log(`[GET /track/${id}] Setting Redis cache with TTL ${REDIS_TTL}s`);
    await redis.setex(`track:${id}`, REDIS_TTL, JSON.stringify(result.Item));

    const totalTime = Date.now() - startTime;
    console.log(`[GET /track/${id}] DynamoDB miss, cached in Redis (${totalTime}ms)`);

    res.json({
      success: true,
      source: 'dynamodb',
      data: result.Item,
      responseTime: totalTime
    });
  } catch (error) {
    const errorTime = Date.now() - startTime;
    console.error(`[GET /track/${id}] Error: ${error.message} (${errorTime}ms)`);
    res.status(500).json({
      success: false,
      error: error.message,
      responseTime: errorTime
    });
  }
});

/**
 * POST /track
 * Create or update tracking record
 * - Write to DynamoDB
 * - Set Redis cache
 */
app.post('/track', async (req, res) => {
  const startTime = Date.now();
  const id = req.body.id || uuidv4();
  const payload = req.body.payload || {};

  try {
    console.log(`[POST /track] Creating/updating record ID: ${id}`);

    const item = {
      id,
      payload,
      timestamp: new Date().toISOString(),
      ttl: Math.floor(Date.now() / 1000) + 86400 // 24 hours for DynamoDB TTL
    };

    // Write to DynamoDB
    const params = {
      TableName: TRACKING_TABLE,
      Item: item
    };

    await dynamodb.put(params).promise();
    console.log(`[POST /track] Record written to DynamoDB: ${id}`);

    // Set Redis cache
    await redis.setex(`track:${id}`, REDIS_TTL, JSON.stringify(item));
    console.log(`[POST /track] Record cached in Redis: ${id}`);

    const responseTime = Date.now() - startTime;

    res.status(201).json({
      success: true,
      id,
      message: 'Record created/updated successfully',
      responseTime
    });
  } catch (error) {
    const errorTime = Date.now() - startTime;
    console.error(`[POST /track] Error: ${error.message} (${errorTime}ms)`);
    res.status(500).json({
      success: false,
      error: error.message,
      responseTime: errorTime
    });
  }
});

/**
 * GET /stats
 * Return basic service statistics
 */
app.get('/stats', async (req, res) => {
  try {
    const info = await redis.info('stats');
    res.json({
      success: true,
      redis_connected: redis.status === 'ready',
      dynamodb_table: TRACKING_TABLE,
      aws_region: AWS_REGION,
      timestamp: new Date().toISOString()
    });
  } catch (error) {
    console.error('[GET /stats] Error:', error.message);
    res.status(500).json({
      success: false,
      error: error.message
    });
  }
});

// Error handling for unmatched routes
app.use((req, res) => {
  res.status(404).json({
    success: false,
    error: 'Not found'
  });
});

// Global error handler
app.use((err, req, res, next) => {
  console.error('[Express] Error:', err.message);
  res.status(500).json({
    success: false,
    error: 'Internal server error',
    message: err.message
  });
});

// Start the server
const server = app.listen(PORT, () => {
  console.log(`
╔════════════════════════════════════════════╗
║       Tracking Service Started            ║
╠════════════════════════════════════════════╣
║ Port:            ${PORT.toString().padEnd(27)} ║
║ DynamoDB Table:  ${TRACKING_TABLE.padEnd(27)} ║
║ AWS Region:      ${AWS_REGION.padEnd(27)} ║
║ Redis Endpoint:  ${REDIS_ENDPOINT.padEnd(27)} ║
║ Redis Port:      ${REDIS_PORT.toString().padEnd(27)} ║
╚════════════════════════════════════════════╝
  `);
});

// Graceful shutdown
process.on('SIGTERM', async () => {
  console.log('\n[SIGTERM] Shutting down gracefully...');
  server.close(async () => {
    console.log('[SIGTERM] HTTP server closed');
    try {
      await redis.quit();
      console.log('[SIGTERM] Redis connection closed');
    } catch (err) {
      console.error('[SIGTERM] Redis error during shutdown:', err.message);
    }
    process.exit(0);
  });
});

process.on('SIGINT', async () => {
  console.log('\n[SIGINT] Shutting down gracefully...');
  server.close(async () => {
    console.log('[SIGINT] HTTP server closed');
    try {
      await redis.quit();
      console.log('[SIGINT] Redis connection closed');
    } catch (err) {
      console.error('[SIGINT] Redis error during shutdown:', err.message);
    }
    process.exit(0);
  });
});
