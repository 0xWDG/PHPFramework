//
// PHP Framework
// PHPFramework is a collection of the most common PHP functions, implemented in Swift.
//
// https://github.com/0xWDG/PHPFramework
//
// File:    PHPFrameworkPOSIX.h
// Created: 14-DEC-2026
// Creator: Wesley de Groot | @0xWDG
// Issue:   #6 (DateTime Functions)

#ifndef PHPFRAMEWORK_POSIX_H
#define PHPFRAMEWORK_POSIX_H

#include <time.h>

/// Parses POSIX calendar fields and returns a pointer to the unparsed suffix.
char *phpframework_strptime(const char *input, const char *format, struct tm *fields);

#endif
