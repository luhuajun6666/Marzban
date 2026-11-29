// Marzban's app root for Prisma Compute.
import { appRoot } from '@prisma/composer';
import { publicUrl, rawPostgres, variable } from '@prisma/composer-prisma-cloud';
import service from './service.mjs';

export default appRoot('marzban', ({ provision }) => {
  const sudoUsername = provision(variable({ name: 'SUDO_USERNAME' })); // Initial sudo admin's username for the panel.
  const sudoPassword = provision(variable.secret({ name: 'SUDO_PASSWORD' })); // Initial sudo admin's password for the panel.

  const db = provision(rawPostgres({ name: 'db' }));
  const web = provision(service, {
    deps: { db },
    input: { sudoUsername, sudoPassword },
  });
  provision(publicUrl({ id: 'site', url: publicUrl.prismaBuild(), target: web.http }));
});
