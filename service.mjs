// The Marzban web service's declaration. The built server entry imports this
// file to read its database binding, its input and its port.
import { compute, rawPostgres } from '@prisma/composer-prisma-cloud';
import { rawHttpContract } from '@prisma/composer/http';
import nodeBuild from '@prisma/composer/node';
import { field, secretString } from '@prisma/composer/arktype';
import { type } from 'arktype';

export default compute({
  name: 'web',
  deps: { db: rawPostgres() },
  input: type({
    sudoUsername: field(type('string')),
    sudoPassword: secretString(),
  }),
  build: nodeBuild({
    module: import.meta.url,
    dir: './dist',
    entry: 'server.mjs',
    dependencies: 'external',
  }),
  expose: { http: rawHttpContract },
});
