// The entry Prisma Compute boots. It reads the typed service values (the
// database binding, the declared input, the reserved port) and hands them to
// the Python process as its environment, then stays alive while it runs.
import { spawn } from 'node:child_process';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import service from './service.mjs';

const here = path.dirname(fileURLToPath(import.meta.url));
const { db } = service.load();
const { sudoUsername, sudoPassword } = service.input();
const port = service.port();

// The artifact ships its own CPython 3.12 (the Docker image's version).
const pyBin = path.join(here, 'python-runtime', 'bin', 'python3');
const pyBinDir = path.join(here, 'python-runtime', 'bin');

// SQLAlchemy needs an explicit driver; the artifact vendors the pure-Python pg8000 one.
const dbUrl = db.url.replace(/^postgres:\/\//, 'postgresql+pg8000://');

const env = {
  PATH: `${pyBinDir}:${process.env.PATH}`,
  HOME: process.env.HOME ?? '/home/user',
  LANG: process.env.LANG ?? 'C.UTF-8',
  PYTHONPATH: path.join(here, 'python'),
  PYTHONUNBUFFERED: '1',
  SQLALCHEMY_DATABASE_URL: dbUrl,
  UVICORN_HOST: '0.0.0.0',
  UVICORN_PORT: String(port),
  UVICORN_BIND_HOST: '0.0.0.0',
  XRAY_EXECUTABLE_PATH: path.join(here, 'bin', 'xray'),
  XRAY_ASSETS_PATH: path.join(here, 'share', 'xray'),
  XRAY_JSON: path.join(here, 'xray_config.json'),
  SUDO_USERNAME: sudoUsername,
  SUDO_PASSWORD: sudoPassword.expose(),
};

const child = spawn(pyBin, ['-m', 'alembic', 'upgrade', 'head'], {
  cwd: here,
  env,
  stdio: ['ignore', 'inherit', 'inherit'],
});
child.on('exit', (code) => {
  if (code !== 0) process.exit(code ?? 1);
  const app = spawn(pyBin, ['main.py'], { cwd: here, env, stdio: ['ignore', 'inherit', 'inherit'] });
  app.on('exit', (exitCode, signal) => process.exit(signal ? 1 : (exitCode ?? 1)));
  for (const signal of ['SIGTERM', 'SIGINT']) process.on(signal, () => app.kill(signal));
});
