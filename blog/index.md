---
title: Blog
description: Release notes and news from the xcodon project.
sidebar: false
prev: false
next: false
aside: false
editLink: false
---

<script setup>
import { withBase } from 'vitepress'
import { data as posts } from './posts.data'
</script>

# Blog

Release notes and news from the xcodon project.

<div class="xb-list">
  <article v-for="post in posts" :key="post.url" class="xb-item">
    <time :datetime="post.date">{{ post.dateText }}</time>
    <h2><a :href="withBase(post.url)">{{ post.title }}</a></h2>
    <p>{{ post.description }}</p>
  </article>
</div>
