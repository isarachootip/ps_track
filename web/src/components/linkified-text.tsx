'use client';

import { Fragment } from 'react';
import { ExternalLink } from 'lucide-react';
import { extractUniqueLinks, parseTextLinks } from '@/lib/domain/linkify';

interface LinkifiedTextProps {
  text: string;
}

export function LinkifiedText({ text }: LinkifiedTextProps) {
  const segments = parseTextLinks(text);

  return (
    <>
      {segments.map((segment, index) => {
        if (segment.type === 'text') {
          return <Fragment key={index}>{segment.value}</Fragment>;
        }
        return (
          <a
            key={index}
            href={segment.href}
            target="_blank"
            rel="noopener noreferrer"
            onClick={(e) => e.stopPropagation()}
            className="break-all font-medium text-sky-700 underline decoration-sky-400/80 underline-offset-2 hover:text-sky-900"
          >
            {segment.text}
            <ExternalLink
              className="ml-0.5 inline h-3 w-3 shrink-0 align-baseline"
              aria-hidden="true"
            />
          </a>
        );
      })}
    </>
  );
}

interface DetectedLinksBarProps {
  text: string;
}

export function DetectedLinksBar({ text }: DetectedLinksBarProps) {
  const links = extractUniqueLinks(text);
  if (links.length === 0) return null;

  return (
    <div className="flex flex-wrap items-center gap-1.5">
      {links.map((link) => (
        <a
          key={link.href}
          href={link.href}
          target="_blank"
          rel="noopener noreferrer"
          className="inline-flex max-w-full items-center gap-1 rounded-lg border border-sky-200 bg-sky-50 px-2.5 py-1 text-xs font-medium text-sky-700 transition hover:bg-sky-100 hover:text-sky-900"
        >
          <ExternalLink className="h-3 w-3 shrink-0" aria-hidden="true" />
          <span className="truncate">{link.text}</span>
        </a>
      ))}
    </div>
  );
}
