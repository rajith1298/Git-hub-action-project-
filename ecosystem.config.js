// ecosystem.config.js  –  PM2 process config
module.exports = {
  apps: [
    {
      name:        'my-node-app',
      script:      'src/app.js',
      instances:   1,
      autorestart: true,
      watch:       false,
      max_memory_restart: '200M',
      env: {
        NODE_ENV:    'production',
        PORT:        3000,
        DB_HOST:     'localhost',
        DB_USER:     'Nivas',
        DB_PASSWORD: 'Nivas',   // ← you will change this on EC2
        DB_NAME:     'myappdb',
        JWT_SECRET:  'Nivas@App2026Secret!',   // ← just make up any long string
      }
    }
  ]
};

