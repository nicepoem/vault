## LLM

### 什么是 LLM

LLM 全称为 Large Language Model（大语言模型），简称大模型。

它是一种基于深度学习技术训练出来的大规模神经网络模型，主要用于理解和生成自然语言，也可以处理代码、图像等多种类型的数据（取决于模型架构）。

常见的大语言模型：

- GPT：OpenAI 开发。
- Claude：Anthropic 开发。
- Gemini：Google 开发。
- Llama：Meta 开发。
- DeepSeek：DeepSeek 开发。

### LLM 的底层工作原理

目前主流大语言模型通常采用 Transformer 架构。

Transformer 最重要的机制之一是 Attention（注意力机制）。

它的作用是：让模型在处理当前 Token 时，能够结合上下文中其他 Token 的信息，判断哪些信息更加重要。

例如：

> 小明把苹果放在桌子上，因为它太重了。

这里的「它」究竟指什么？

模型需要结合上下文，判断「它」与「苹果」之间的关联。

Transformer 通过注意力机制学习这种上下文关系。

###    LLM 是如何生成回答的？

大语言模型最核心的生成机制可以简单理解为：根据已经输入的上下文，预测下一个 Token。

例如输入：

> 今天天气非常

模型可能预测：

| 候选 Token | 概率（示意） |
| ---------- | ------------ |
| 好         | 65%          |
| 热         | 20%          |
| 冷         | 10%          |
| 糟糕       | 5%           |

假设模型选择了「好」，接下来继续预测：

```
今天天气非常好，
```

然后继续生成下一个 Token，不断重复这个过程，最终形成完整回答，这叫做自回归生成（Autoregressive Generation）。

需要注意：模型不是简单地从数据库中搜索一段现成答案，而是通过训练得到的参数和当前上下文计算生成结果。

## Token

### 1. 什么是 Token？

Token 是大语言模型处理文本的基本单位。

它不完全等于汉字、单词或标点符号，而是由模型使用的分词算法（Tokenizer）切分出来的文本单元。

例如：

```
Hello World
```

可能被切分为：

```
["Hello", " World"]
```

中文：

```
我喜欢学习 Linux
```

可能被切分为：

```
["我", "喜欢", "学习", " Linux"]
```

注意：具体如何切分，取决于模型使用的 Tokenizer，不同模型可能不一样。

### 2. Token 为什么重要？

Token 是衡量大模型输入和输出规模的重要单位。

它直接影响：

1. 上下文窗口的使用量。
2. API 调用成本。
3. 模型能够处理的文本长度。
4. 模型生成回答的长度。

例如：

假设一个模型支持 128K Context Window。

这表示它能够在一次上下文处理过程中容纳约 128K 个 Token，而不是 128K 个汉字。

### 3. Token 的处理流程

通常可以分为三个阶段：

1. Tokenization：将输入文本切分为 Token。
2. Token ID：将每个 Token 映射成对应的数字编号。
3. Embedding：将 Token ID 转换为向量表示，供神经网络处理。

例如：

```
原始文本：
我喜欢 Linux

Token：
["我", "喜欢", " Linux"]

Token ID：
[1234, 5678, 9012]

Embedding：
[0.12, -0.35, 0.78, ...]
```

上面的数字仅为示意。

理解重点：计算机并不是直接理解文字，而是通过数字和向量来处理语言信息。大模型处理数据的最基本单元

## Context

Context 是模型在一次请求中能够接收到并用于生成回答的上下文信息总和。

它不只是用户当前输入的问题，还可能包括：

- System Prompt：系统指令。
- Developer Instructions：开发者指令。
- User Prompt：用户输入。
- Conversation History：历史对话。
- Tool Results：工具执行结果。
- Retrieved Documents：检索到的外部资料。
- Other Metadata：其他模型输入信息。

## Context Windowns

大模型的 Context 最多能够存储的 Token 量

## Prompt

提示词，用户或系统当前给大模型下达的具体指令或问题

User Prompt

System Prompt

## Tool

大模型用来感知和影响外部环境的函数

## MCP

> Model Context Protool  模型上下文协议

统一的工具接入格式的标准协议

## Agent

能自主规划和调用工具、直至解决用户问题的程序

## Agen Skill

给 Agent 看的说明文档规范文件：SKILL.md