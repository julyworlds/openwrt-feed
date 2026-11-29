#!/usr/bin/ucode
// SPDX-License-Identifier: GPL-2.0-only
//
// unblock profiles: a configuration file in the format of /etc/config/unblock.
//
//   profile export           print the configuration of the case, without
//                            what belongs to this router (see LOCAL)
//   profile import <file>    each section of the file replaces the section of
//                            the same name (the others are kept); what belongs
//                            to this router is kept unless the file sets it

import { cursor } from 'uci';
import { mkdtemp, writefile, readfile, unlink, rmdir, stdout, stderr } from 'fs';

// The tests point these to temporary directories.
const CONFDIR = getenv('UNBLOCK_CONFDIR') || '/etc/config';
const SAVEDIR = getenv('UNBLOCK_SAVEDIR');

const TYPES = { globals: true, exit: true, source: true, detector: true, check: true, static: true };

// Options that belong to this router, not to the case: the interface of an
// exit and whether the service is enabled.
const LOCAL = { exit: ['interface'], globals: ['enabled'] };

function is_local(type, key) {
	return index(LOCAL[type] || [], key) >= 0;
}

function fail(msg) {
	stderr.write(msg + '\n');
	exit(1);
}

function valid_name(name) {
	return match(name, /^[A-Za-z0-9_]{1,24}$/) != null;
}

function quote(value) {
	return "'" + join("'\\''", split(value, "'")) + "'";
}

function cmd_export() {
	const c = cursor(CONFDIR);

	if (!c.load('unblock'))
		fail('no unblock configuration');
	let out = '# unblock profile: exits without their interface and without the enabled\n' +
		'# switch, which belong to each router; choose them after importing.\n';
	c.foreach('unblock', null, s => {
		out += `\nconfig ${s['.type']} ${quote(s['.name'])}\n`;
		for (let key in s) {
			if (substr(key, 0, 1) == '.' || is_local(s['.type'], key))
				continue;
			if (type(s[key]) == 'array')
				for (let v in s[key])
					out += `\tlist ${key} ${quote(v)}\n`;
			else
				out += `\toption ${key} ${quote(s[key])}\n`;
		}
	});
	stdout.write(out);
}

function cmd_import(file) {
	const text = readfile(file);

	if (text == null)
		fail(`can't read ${file}`);

	// parse the file on its own, as the "unblock" package of a temporary directory
	const dir = mkdtemp('/tmp/unblock-profile-XXXXXX');
	writefile(dir + '/unblock', text);
	const src = cursor(dir);
	const loaded = src.load('unblock');
	const sections = [];

	src.foreach('unblock', null, s => { push(sections, s); });
	unlink(dir + '/unblock');
	rmdir(dir);
	if (!loaded || !length(sections))
		fail('not an unblock profile: no sections');

	for (let s in sections) {
		if (!TYPES[s['.type']])
			fail(`not an unblock profile: section type "${s['.type']}"`);
		if (!valid_name(s['.name']))
			fail(`bad section name "${s['.name']}" (letters, digits and "_", 24 at most)`);
	}

	const dst = SAVEDIR ? cursor(CONFDIR, SAVEDIR) : cursor(CONFDIR);
	dst.load('unblock');
	for (let s in sections) {
		// what belongs to this router stays, unless the file sets it
		const kept = {};
		for (let key in LOCAL[s['.type']] || []) {
			const value = dst.get('unblock', s['.name'], key);
			if (value != null && s[key] == null)
				kept[key] = value;
		}
		dst.delete('unblock', s['.name']);
		dst.set('unblock', s['.name'], s['.type']);
		for (let key in s)
			if (substr(key, 0, 1) != '.')
				dst.set('unblock', s['.name'], key, s[key]);
		for (let key in kept)
			dst.set('unblock', s['.name'], key, kept[key]);
	}
	if (!dst.save('unblock') || !dst.commit('unblock'))
		fail('failed to save the configuration');
	print(`${length(sections)} section(s) imported\n`);
}

if (ARGV[0] == 'export')
	cmd_export();
else if (ARGV[0] == 'import' && ARGV[1])
	cmd_import(ARGV[1]);
else
	fail('usage: profile export | import <file>');
