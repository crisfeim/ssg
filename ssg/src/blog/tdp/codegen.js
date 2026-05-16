var CodeGenCore = (() => {
    class LLM7Client {
        model = "gpt-3.5-turbo";
    url = "https://api.llm7.io/v1/chat/completions";
    async send(messages) {
      const response = await fetch(this.url, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ model: this.model, messages, stream: false })
      });
      if (!response.ok) throw new Error(`LLM7 error ${response.status}`);
      const data = await response.json();
      return data.choices[0].message.content;
    }
  }

  class EvalRunner {
    run(code) {
      const assertHelpers = `
        function assertEqual(actual, expected) {
          if (actual !== expected) throw new Error(\`Assertion failed: expected \${expected}, but got \${actual}\`);
        }
      `;
      try {
        eval(assertHelpers + "\n" + code);
        return { isValid: true };
      } catch (error) {
        return { isValid: false, stdErr: String(error) };
      }
    }
  }

  class Iterator {
    async iterate(nTimes, action, until) {
      let currentIteration = 0;
      let result;
      while (currentIteration < nTimes) {
        result = await action();
        if (until(result)) return result;
        currentIteration++;
      }
      return result;
    }
  }

  class ObservableIterator extends Iterator {
    constructor(iterator) {
      super();
      this.iterator = iterator;
    }
    async iterate(nTimes, action, until) {
      let iterationCount = 0;
      const wrappedAction = async () => {
        iterationCount++;
        const result = await action();
        this.onStatusChange?.(result.isValid ? "success" : "failure");
        this.onIterationChange?.(iterationCount);
        this.onGeneratedCode?.(result.generatedCode);
        return result;
      };
      return await super.iterate(nTimes, wrappedAction, until);
    }
  }

  class Coordinator {
    constructor(client, runner, iterator) {
      this.client = client;
      this.runner = runner;
      this.iterator = iterator;
    }
    async generate(systemPrompt, specs, maxIterations) {
      let previousStderr;
      return await this.iterator.iterate(
        maxIterations,
        async () => {
          const messages = [{ role: "system", content: systemPrompt }, { role: "user", content: specs }];
          if (previousStderr) messages.push({ role: "assistant", content: previousStderr });

          const raw = await this.client.send(messages);
          const cleanCode = raw.replace(/```[\s\S]*?\n|```/g, "").trim();
          const runResult = this.runner.run(`${cleanCode}\n${specs}`);

          return { generatedCode: cleanCode, stdErr: runResult.stdErr, isValid: runResult.isValid };
        },
        (result) => {
          previousStderr = result.stdErr;
          return result.isValid;
        }
      );
    }
  }

  const defaultSystemPrompt = () => `Implement ONLY the required JavaScript class/logic.
    NO markdown blocks, NO comments, NO test code, NO function calls.
    Just the implementation.`;

  return {
    llm7ViewModel: (maxIterations, observers) => {
      const observedIterator = new ObservableIterator(new Iterator());
      const coordinator = new Coordinator(new LLM7Client(), new EvalRunner(), observedIterator);

      observedIterator.onIterationChange = observers.onIteration;
      observedIterator.onStatusChange = observers.onStatus;
      observedIterator.onGeneratedCode = observers.onCode;

      return {
        maxIterations,
        run: async function(specs) {
          observers.onStatus?.("loading");
          observers.onCode?.('');
          observers.onIteration?.(0);

          try {
            await coordinator.generate(defaultSystemPrompt(), specs, this.maxIterations);
          } catch (e) {
            observers.onStatus?.("failure");
            observers.onCode?.(e);
          }
        }
      };
    }
  };
})();
